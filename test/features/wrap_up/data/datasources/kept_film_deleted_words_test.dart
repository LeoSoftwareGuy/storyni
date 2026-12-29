import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/features/photo/data/services/small_photo_copies.dart';
import 'package:traviato/features/wrap_up/data/datasources/supabase_wrap_up_remote_data_source.dart';

class _NoCopies implements SmallPhotoCopies {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      fail('a kept film needs no small copies');
}

/// Opening a kept film whose memory lost a note or a photo (#684).
void main() {
  const deletedAt = '2026-12-29T10:00:00+00:00';
  late List<String> calls;

  Future<SupabaseWrapUpRemoteDataSource> source({
    required String? markedAt,
    int rebuildStatus = 200,
  }) async {
    calls = [];
    var mark = markedAt;
    http.Response answer(Object body, int status, http.Request request) =>
        http.Response(
          jsonEncode(body),
          status,
          headers: {'content-type': 'application/json'},
          request: request,
        );
    final client = SupabaseClient(
      'http://localhost',
      'anon',
      httpClient: MockClient((request) async {
        if (request.url.path.contains('/functions/')) {
          calls.add('rebuild ${(jsonDecode(request.body) as Map)['rebuild']}');
          if (rebuildStatus == 200) mark = null;
          return answer({'error': 'no'}, rebuildStatus, request);
        }
        calls.add('read');
        return answer(
          [
            {
              'content': <String, dynamic>{},
              'generated_at': '2026-09-01T00:00:00Z',
              'published_at': '2026-09-02T00:00:00Z',
              'words_deleted_at': mark,
            },
          ],
          200,
          request,
        );
      }),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(client.dispose);
    String part(Object json) =>
        base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final expiresAt =
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
        1000;
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${part({'alg': 'HS256'})}.${part({'exp': expiresAt})}.c2ln',
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in': 86400,
        'user': {
          'id': 'u1',
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
        },
      }),
    );
    return SupabaseWrapUpRemoteDataSource(
      client: client,
      smallCopies: _NoCopies(),
    );
  }

  test('is built again first, then read', () async {
    final films = await source(markedAt: deletedAt);
    // The empty film above may not parse; only the calls matter here.
    try {
      await films.getOrGenerate('t1', language: 'en');
    } on AppException catch (_) {}
    expect(calls, ['read', 'rebuild true', 'read']);
  });

  test("doesn't play when that fails", () async {
    final films = await source(markedAt: deletedAt, rebuildStatus: 500);
    await expectLater(
      films.getOrGenerate('t1', language: 'en'),
      throwsA(isA<ServerException>()),
    );
    expect(calls, ['read', 'rebuild true']);
  });

  test('is read as stored without a mark', () async {
    final films = await source(markedAt: null);
    try {
      await films.getOrGenerate('t1', language: 'en');
    } on AppException catch (_) {}
    expect(calls, ['read']);
  });
}
