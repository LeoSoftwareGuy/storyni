import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/push_auth_emails.dart';

/// The hosted project: our settings, and others the push must never write
/// (#691).
class _FakeApi implements AuthSettingsApi {
  _FakeApi(this.settings);

  final Map<String, Object?> settings;
  final updates = <Map<String, String>>[];

  /// What a badly behaved push would also change.
  Map<String, Object?> sideEffects = {};

  @override
  Future<Map<String, Object?>> read() async => {...settings};

  @override
  Future<void> update(Map<String, String> changes) async {
    updates.add(changes);
    settings.addAll({...changes, ...sideEffects});
  }
}

void main() {
  const emails = [
    'confirmation',
    'recovery',
    'email_change',
    'magic_link',
    'reauthentication',
  ];
  final declared = declaredSettings('.');

  Map<String, Object?> live() => {
    ...declared,
    'mailer_autoconfirm': false,
    'external_apple_enabled': true,
    'smtp_pass': 'a-secret',
  };

  late _FakeApi api;
  late StringBuffer out;
  setUp(() {
    api = _FakeApi(live());
    out = StringBuffer();
  });

  Future<int> push({bool apply = false, String? Function()? ask}) =>
      pushAuthEmails(
        declared: declared,
        api: api,
        apply: apply,
        ask: ask,
        out: out,
      );

  test('the hosted config holds the emails, Site URL and redirects only', () {
    expect(declared.keys, {
      'site_url',
      'uri_allow_list',
      for (final email in emails) ...{
        'mailer_subjects_$email',
        'mailer_templates_${email}_content',
      },
    });
    expect(declared['site_url'], 'https://storyni.app/confirmed');
    expect(
      declared['uri_allow_list'],
      contains(',com.leo.storyni://reset-callback'),
    );
    for (final email in emails) {
      expect(
        declared['mailer_templates_${email}_content'],
        File('supabase/templates/$email.html').readAsStringSync(),
      );
    }
  });

  group('a config it cannot read in full is refused', () {
    for (final (name, line) in [
      ('an unknown setting', 'enable_signup = "true"'),
      ('a value that is not a string', 'jwt_expiry = 3600'),
    ]) {
      test(name, () {
        final root = Directory.systemTemp.createTempSync('push_auth_emails');
        addTearDown(() => root.deleteSync(recursive: true));
        File('${root.path}/supabase/hosted/config.toml')
          ..createSync(recursive: true)
          ..writeAsStringSync('[auth]\n$line\n');
        expect(() => declaredSettings(root.path), throwsFormatException);
      });
    }
  });

  test('without --apply it shows the change and sends nothing', () async {
    api.settings['site_url'] = 'http://127.0.0.1:3000';
    expect(await push(ask: () => fail('must not ask')), 0);
    expect(api.updates, isEmpty);
    expect('$out', contains('- http://127.0.0.1:3000'));
    expect('$out', contains('+ https://storyni.app/confirmed'));
    expect('$out', contains('Nothing was sent'));
  });

  test('--apply without a terminal sends nothing', () async {
    api.settings['site_url'] = 'http://127.0.0.1:3000';
    expect(await push(apply: true), 1);
    expect(api.updates, isEmpty);
  });

  test('anything but y sends nothing', () async {
    api.settings['site_url'] = 'http://127.0.0.1:3000';
    for (final answer in ['n', '', 'yes please', null]) {
      expect(await push(apply: true, ask: () => answer), 1);
    }
    expect(api.updates, isEmpty);
  });

  test('y sends only the settings that changed', () async {
    api.settings
      ..['site_url'] = 'http://127.0.0.1:3000'
      ..['mailer_subjects_recovery'] = 'Old subject';
    expect(await push(apply: true, ask: () => 'y'), 0);
    expect(api.updates.single, {
      'site_url': declared['site_url'],
      'mailer_subjects_recovery': declared['mailer_subjects_recovery'],
    });
    expect(api.settings, live());
    expect('$out', contains('No other setting changed'));
  });

  test('a new project gets every declared setting and no other', () async {
    api.settings.removeWhere((key, _) => declared.containsKey(key));
    expect(await push(apply: true, ask: () => 'y'), 0);
    expect(api.updates.single, declared);
  });

  test('another setting changing is reported, without its value', () async {
    api
      ..settings['site_url'] = 'http://127.0.0.1:3000'
      ..sideEffects = {'smtp_pass': 'b-secret'};
    expect(await push(apply: true, ask: () => 'y'), 1);
    expect('$out', contains('OTHER settings changed, check them: smtp_pass'));
    expect('$out', isNot(contains('secret')));
  });

  test('order, line endings and outer space are not changes', () async {
    const template = 'mailer_templates_recovery_content';
    api.settings
      ..['uri_allow_list'] = declared['uri_allow_list']!
          .split(',')
          .reversed
          .join(', ')
      ..[template] = '${declared[template]!.trim().replaceAll('\n', '\r\n')} ';
    expect(await push(apply: true, ask: () => fail('must not ask')), 0);
    expect(api.updates, isEmpty);
    expect('$out', contains('Nothing to send'));
  });
}
