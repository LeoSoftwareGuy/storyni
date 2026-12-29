/// What a crash report may hold (#670): the error's type and its stack
/// trace. Its message is dropped, as it can quote a note, a name or a link,
/// and so is everything else the SDK attaches.
///
/// Reports of native crashes never pass through Dart: `CrashReportFilter`
/// in `ios/Runner` applies the same rules to them. Change both together.
abstract final class CrashReportFilter {
  static const eventName = r'$exception';

  /// Stands in for the message, so PostHog still shows something.
  static const messageNotSent = 'message not sent';

  static const _frameKeys = {
    'abs_path',
    'colno',
    'filename',
    'function',
    'image_addr',
    'in_app',
    'instruction_addr',
    'lang',
    'lineno',
    'module',
    'package',
    'platform',
    'symbol_addr',
    'synthetic',
  };

  static const _imageKeys = {
    'arch',
    'debug_id',
    'image_addr',
    'image_size',
    'image_vmaddr',
    'type',
  };

  /// A type is a name in code. Anything else could be free text.
  static final _typeName = RegExp(r'^[\w$.<>?,]{1,100}$');

  static Map<String, Object> call(Map<String, Object> properties) => {
    r'$exception_level': ?_text(properties[r'$exception_level']),
    r'$exception_list': [
      for (final error in _maps(properties[r'$exception_list'])) _error(error),
    ],
    r'$debug_images': [
      for (final image in _maps(properties[r'$debug_images']))
        _only(image, _imageKeys),
    ],
  };

  static Map<String, Object> _error(Map<Object?, Object?> error) {
    final type = error['type'];
    final mechanism = error['mechanism'];
    final trace = error['stacktrace'];
    return {
      'type': type is String && _typeName.hasMatch(type) ? type : 'Error',
      'value': messageNotSent,
      if (mechanism is Map)
        'mechanism': _only(mechanism, const {'handled', 'synthetic', 'type'}),
      if (trace is Map)
        'stacktrace': {
          'type': 'raw',
          'frames': [
            for (final frame in _maps(trace['frames']))
              _only(frame, _frameKeys),
          ],
        },
    };
  }

  static String? _text(Object? value) => value is String ? value : null;

  static Iterable<Map<Object?, Object?>> _maps(Object? list) =>
      list is List ? list.whereType<Map<Object?, Object?>>() : const [];

  static Map<String, Object> _only(
    Map<Object?, Object?> map,
    Set<String> keys,
  ) => {for (final key in keys) key: ?map[key]};
}
