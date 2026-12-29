import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/storyni_director_answer.dart';
import 'storyni_director_remote_data_source.dart';

class SupabaseStoryniDirectorRemoteDataSource
    implements StoryniDirectorRemoteDataSource {
  SupabaseStoryniDirectorRemoteDataSource({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  Future<StoryniDirectorAnswer?> fetch() => _run(() async {
    final row = await _client
        .from(Tables.storyniDirector)
        .select('enabled, wording_version')
        .maybeSingle();
    return row == null ? null : storyniDirectorAnswerFromRow(row);
  });

  @override
  Future<StoryniDirectorAnswer> send(
    StoryniDirectorAnswer answer, {
    required Duration answeredAgo,
  }) => _run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      DBFunctions.setStoryniDirector,
      params: {
        'p_enabled': answer.enabled,
        'p_wording_version': answer.wordingVersion,
        'p_answered_seconds_ago': answeredAgo.inSeconds,
      },
    );
    return storyniDirectorAnswerFromRow(row);
  });

  Future<T> _run<T>(Future<T> Function() call) async {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(
        message: 'User is not authenticated',
      );
    }
    try {
      return await call();
    } on PostgrestException catch (e) {
      throw DatabaseException(message: e.message);
    } on SocketException {
      throw const NetworkException();
    } on ClientException {
      // How the HTTP client reports no connection.
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }
}

StoryniDirectorAnswer storyniDirectorAnswerFromRow(Map<String, dynamic> row) =>
    StoryniDirectorAnswer(
      enabled: row['enabled'] as bool,
      wordingVersion: row['wording_version'] as int,
    );
