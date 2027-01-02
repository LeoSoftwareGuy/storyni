import 'dart:convert';
import 'dart:io';

/// Sends the sign-in emails and their settings to a hosted Supabase project
/// (#612). `supabase config push` also writes the CLI's default for every
/// setting a config leaves out (#691), so this sends only [declaredSettings]
/// through the Management API. Run it with `tool/push_auth_emails.sh`.
Future<void> main(List<String> args) async {
  final apply = args.contains('--apply');
  final refs = args.where((arg) => arg != '--apply').toList();
  if (refs.length != 1 || !RegExp(r'^[a-z]{20}$').hasMatch(refs.single)) {
    stderr.writeln('Usage: tool/push_auth_emails.sh <project-ref> [--apply]');
    exitCode = 64;
    return;
  }
  final token = _accessToken();
  if (token == null) {
    stderr.writeln('Set SUPABASE_ACCESS_TOKEN, or run this in a terminal.');
    exitCode = 64;
    return;
  }
  final client = HttpClient();
  try {
    exitCode = await pushAuthEmails(
      declared: declaredSettings(Directory.current.path),
      api: ManagementApi(client, refs.single, token),
      apply: apply,
      ask: stdin.hasTerminal && stdout.hasTerminal
          ? () {
              stdout.write('Send this to ${refs.single}? [y/N] ');
              return stdin.readLineSync();
            }
          : null,
      out: stdout,
    );
  } on Exception catch (e) {
    stderr.writeln('Failed: $e');
    exitCode = 1;
  } finally {
    client.close();
  }
}

String? _accessToken() {
  final token = Platform.environment['SUPABASE_ACCESS_TOKEN'];
  if (token != null && token.isNotEmpty) return token;
  if (!stdin.hasTerminal) return null;
  stdout.write('Supabase access token (not shown): ');
  stdin.echoMode = false;
  try {
    final typed = stdin.readLineSync()?.trim();
    return typed == null || typed.isEmpty ? null : typed;
  } finally {
    stdin.echoMode = true;
    stdout.writeln();
  }
}

/// A project's auth settings, by the Management API's names.
abstract interface class AuthSettingsApi {
  Future<Map<String, Object?>> read();
  Future<void> update(Map<String, String> settings);
}

class ManagementApi implements AuthSettingsApi {
  ManagementApi(this._client, String ref, this._token)
    : _url = Uri.https('api.supabase.com', '/v1/projects/$ref/config/auth');

  final HttpClient _client;
  final Uri _url;
  final String _token;

  @override
  Future<Map<String, Object?>> read() async =>
      jsonDecode(await _send('GET')) as Map<String, Object?>;

  @override
  Future<void> update(Map<String, String> settings) => _send('PATCH', settings);

  Future<String> _send(String method, [Map<String, String>? body]) async {
    final request = await _client.openUrl(method, _url);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    if (response.statusCode ~/ 100 != 2) {
      // Only the API's own message: a body can hold settings.
      String? message;
      try {
        message = (jsonDecode(text) as Map<String, Object?>)['message']
            ?.toString();
      } on Object {
        message = null;
      }
      throw HttpException('$method ${response.statusCode}: ${message ?? ''}');
    }
    return text;
  }
}

/// Shows what would change and, with [apply] and a "y" from [ask] (null when
/// there's no terminal), sends only that. Returns the exit code.
Future<int> pushAuthEmails({
  required Map<String, String> declared,
  required AuthSettingsApi api,
  required bool apply,
  required String? Function()? ask,
  required StringSink out,
}) async {
  final before = await api.read();
  final changes = {
    for (final MapEntry(:key, :value) in declared.entries)
      if (!_same(key, before[key], value)) key: value,
  };
  if (changes.isEmpty) {
    out.writeln('Nothing to send: the project already has these settings.');
    return 0;
  }
  for (final MapEntry(:key, :value) in changes.entries) {
    out.writeln('\n$key');
    _lineChanges(key, before[key], value).forEach(out.writeln);
  }
  out.writeln();
  if (!apply) {
    out.writeln('Nothing was sent. To send it, add --apply.');
    return 0;
  }
  if (ask == null) {
    out.writeln('Nothing was sent: --apply needs a "y" typed in a terminal.');
    return 1;
  }
  if (ask()?.trim().toLowerCase() != 'y') {
    out.writeln('Nothing was sent.');
    return 1;
  }

  await api.update(changes);

  final after = await api.read();
  final missing = [
    for (final MapEntry(:key, :value) in changes.entries)
      if (!_same(key, after[key], value)) key,
  ];
  // Names only: the other settings include secrets.
  final others = [
    for (final key in {...before.keys, ...after.keys})
      if (!changes.containsKey(key) &&
          jsonEncode(before[key]) != jsonEncode(after[key]))
        key,
  ];
  if (missing.isNotEmpty) out.writeln('NOT saved: ${missing.join(', ')}');
  if (others.isNotEmpty) {
    out.writeln('OTHER settings changed, check them: ${others.join(', ')}');
  }
  if (missing.isNotEmpty || others.isNotEmpty) return 1;
  out.writeln('Sent: ${changes.keys.join(', ')}. No other setting changed.');
  return 0;
}

/// What `supabase/hosted/config.toml` declares, by the Management API's
/// names. Throws on a key it doesn't know: nothing is skipped in silence.
Map<String, String> declaredSettings(String root) {
  final settings = <String, String>{};
  final template = RegExp(r'^auth\.email\.template\.([a-z_]+)$');
  final config = File('$root/supabase/hosted/config.toml').readAsLinesSync();
  for (final (:table, :key, :value) in _parse(config)) {
    final email = template.firstMatch(table)?.group(1);
    switch ((table, key, value)) {
      case ('', 'project_id', String()):
        break;
      case ('auth', 'site_url', final String url):
        settings['site_url'] = url;
      case ('auth', 'additional_redirect_urls', final List<String> urls):
        settings['uri_allow_list'] = urls.join(',');
      case (_, 'subject', final String subject) when email != null:
        settings['mailer_subjects_$email'] = subject;
      case (_, 'content_path', final String path) when email != null:
        settings['mailer_templates_${email}_content'] = File(
          '$root/$path',
        ).readAsStringSync();
      default:
        throw FormatException('unknown setting in hosted config: $table.$key');
    }
  }
  return settings;
}

/// The TOML the hosted config uses: tables, strings and lists of strings, each
/// on one line.
Iterable<({String table, String key, Object value})> _parse(
  List<String> lines,
) sync* {
  final header = RegExp(r'^\[([a-z_.]+)\]$');
  final pair = RegExp(r'^([a-z_]+) = (.+)$');
  final literal = RegExp(r"^'([^']*)'$");
  final list = RegExp(r'^\[("[^"\\]*"(, )?)*\]$');
  final basic = RegExp(r'^"([^"\\]*)"$');
  var table = '';
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final name = header.firstMatch(line)?.group(1);
    if (name != null) {
      table = name;
      continue;
    }
    final match = pair.firstMatch(line);
    final text = match?.group(2) ?? '';
    final string = literal.firstMatch(text) ?? basic.firstMatch(text);
    final Object value;
    if (string != null) {
      value = string.group(1)!;
    } else if (list.hasMatch(text)) {
      value = (jsonDecode(text) as List).cast<String>();
    } else {
      throw FormatException('cannot read hosted config line: $line');
    }
    yield (table: table, key: match!.group(1)!, value: value);
  }
}

/// A list's order, line endings and the space around a pasted email don't
/// count as changes.
List<String> _lines(String key, Object? value) {
  final text = '${value ?? ''}'.replaceAll('\r\n', '\n').trim();
  return key == 'uri_allow_list'
      ? (text.split(',').map((url) => url.trim()).toList()..sort())
      : text.split('\n');
}

bool _same(String key, Object? live, String declared) =>
    _lines(key, live).join('\n') == _lines(key, declared).join('\n');

/// The lines that differ, without the ones both share at the start and end.
Iterable<String> _lineChanges(String key, Object? live, String declared) {
  final from = _lines(key, live);
  final to = _lines(key, declared);
  while (from.isNotEmpty && to.isNotEmpty && from.first == to.first) {
    from.removeAt(0);
    to.removeAt(0);
  }
  while (from.isNotEmpty && to.isNotEmpty && from.last == to.last) {
    from.removeLast();
    to.removeLast();
  }
  return [
    for (final line in from) '  - $line',
    for (final line in to) '  + $line',
  ];
}
