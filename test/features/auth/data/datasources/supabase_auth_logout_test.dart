import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/features/auth/data/datasources/supabase_auth_remote_data_source.dart';

/// Log out clears the photos kept on the phone (#681).
void main() {
  Future<SupabaseClient> signedIn(MockClientHandler onRequest) async {
    final client = SupabaseClient(
      'http://localhost',
      'anon',
      httpClient: MockClient(onRequest),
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
    expect(client.auth.currentUser?.id, 'u1');
    return client;
  }

  test('log out empties the photo cache', () async {
    var emptied = 0;
    final client = await signedIn((_) async => http.Response('', 204));
    await SupabaseAuthRemoteDataSource(
      client: client,
      emptyPhotoCache: () async => emptied++,
    ).logout();
    expect(client.auth.currentUser, isNull);
    expect(emptied, 1);
  });

  test('also offline, when the server never hears of it', () async {
    var emptied = 0;
    final client = await signedIn(
      (_) async => throw http.ClientException('offline'),
    );
    await expectLater(
      SupabaseAuthRemoteDataSource(
        client: client,
        emptyPhotoCache: () async => emptied++,
      ).logout(),
      throwsA(isA<AppException>()),
    );
    expect(client.auth.currentUser, isNull);
    expect(emptied, 1);
  });

  test('a cache that cannot be emptied never fails the log out', () async {
    final client = await signedIn((_) async => http.Response('', 204));
    await SupabaseAuthRemoteDataSource(
      client: client,
      emptyPhotoCache: () async => throw StateError('disk'),
    ).logout();
    expect(client.auth.currentUser, isNull);
  });
}
