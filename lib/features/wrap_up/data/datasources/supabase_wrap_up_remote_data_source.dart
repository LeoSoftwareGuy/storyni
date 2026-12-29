import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../photo/data/services/small_photo_copies.dart';
import '../../domain/film_moment_picks.dart';
import '../models/wrap_up_model.dart';
import 'wrap_up_remote_data_source.dart';

class SupabaseWrapUpRemoteDataSource implements WrapUpRemoteDataSource {
  SupabaseWrapUpRemoteDataSource({
    required SupabaseClient client,
    required SmallPhotoCopies smallCopies,
  }) : _client = client,
       _smallCopies = smallCopies;

  final SupabaseClient _client;
  final SmallPhotoCopies _smallCopies;

  void _guardAuthenticated() {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(
        message: 'User is not authenticated',
      );
    }
  }

  @override
  Future<WrapUpModel> getOrGenerate(
    String tripId, {
    required String language,
  }) async {
    _guardAuthenticated();
    try {
      var existing = await _storedFilm(tripId);
      // A note or photo it may show was deleted (#684): the function builds
      // it again from what's left first. If that fails the film doesn't
      // play, rather than play the deleted words.
      if (existing != null && isKeptWithDeletedWords(existing)) {
        await rebuildKept(tripId, language: language);
        existing = await _storedFilm(tripId);
      }
      // Kept forever → frozen, read as stored. A draft always goes through
      // the function, which rebuilds it from current photos/notes (and only
      // calls the AI when its inputs changed) so it never goes stale (#187).
      if (existing != null && isFrozenWrapUpRow(existing)) {
        return WrapUpModel.fromRow(existing);
      }

      // The Storyni Director only looks at small copies (#672): make those
      // that are missing (photos from before them, or a failed upload).
      await _smallCopies.makeMissing(tripId);

      final response = await _client.functions.invoke(
        EdgeFunctions.generateWrapUp,
        body: generateWrapUpBody(tripId, language),
      );
      final data = response.data;
      if (data is! Map) {
        throw const ServerException(
          message: 'Wrap-up generation returned an unexpected response.',
        );
      }
      return WrapUpModel.fromRow({
        'content': data['content'],
        'generated_at': data['generated_at'],
        'published_at': null,
        // Today's AI refreshes are used (#596): the player's hint.
        'refresh_capped': data['refresh_capped'],
        // Film passes (#600): 'full' or 'preview'.
        'access': data['access'],
      });
    } on PostgrestException catch (e) {
      throw _mapPostgrestException(e);
    } on FunctionException catch (e) {
      throw mapFunctionException(e);
    } on SocketException {
      throw const NetworkException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<Map<String, dynamic>?> _storedFilm(String tripId) => _client
      .from(Tables.wrapUps)
      .select('content, generated_at, published_at, words_deleted_at')
      .eq('trip_id', tripId)
      .maybeSingle();

  @override
  Future<bool> hasFilm(String tripId) async {
    _guardAuthenticated();
    try {
      final row = await _client
          .from(Tables.wrapUps)
          .select('trip_id')
          .eq('trip_id', tripId)
          .not('content', 'is', null)
          .maybeSingle();
      return row != null;
    } on PostgrestException catch (e) {
      throw _mapPostgrestException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> publish(String tripId) async {
    _guardAuthenticated();
    try {
      await _client
          .from(Tables.wrapUps)
          .update({'published_at': DateTime.now().toUtc().toIso8601String()})
          .eq('trip_id', tripId);
    } on PostgrestException catch (e) {
      throw _mapPostgrestException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<String> previewFilm(String tripId, List<String> vibes) async {
    _guardAuthenticated();
    try {
      final response = await _client.functions.invoke(
        EdgeFunctions.generateWrapUp,
        body: routePreviewBody(tripId, vibes),
      );
      final data = response.data;
      final preview = data is Map ? data['route_preview'] : null;
      final template = preview is Map ? preview['template'] : null;
      if (template is! String) {
        throw const ServerException(
          message: 'Route preview returned an unexpected response.',
        );
      }
      return template;
    } on FunctionException catch (e) {
      throw mapFunctionException(e);
    } on SocketException {
      throw const NetworkException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> rebuildKept(String tripId, {required String language}) async {
    _guardAuthenticated();
    try {
      await _client.functions.invoke(
        EdgeFunctions.generateWrapUp,
        body: generateWrapUpBody(tripId, language, rebuild: true),
      );
    } on FunctionException catch (e) {
      throw mapFunctionException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }
}

/// The `generate_wrap_up` request: the trip, the UI language the AI writes
/// in (#250), and that this build plays the 16-moment film (#304 — without
/// it the function builds the 8 an older build can play). [rebuild] asks it
/// to re-assemble a kept film (#294). The phone's offset from UTC lets the
/// director read photo times as local times (#363); [now] is for tests.
Map<String, Object> generateWrapUpBody(
  String tripId,
  String language, {
  bool rebuild = false,
  DateTime? now,
}) => {
  'trip_id': tripId,
  'language': language,
  'moment_slots': filmMomentCount,
  'utc_offset_minutes': (now ?? DateTime.now()).timeZoneOffset.inMinutes,
  if (rebuild) 'rebuild': true,
};

/// The `route_preview` request (#628): which film the memory would play
/// with [vibes]. The phone's offset reads photo days as a build does.
Map<String, Object> routePreviewBody(
  String tripId,
  List<String> vibes, {
  DateTime? now,
}) => {
  'trip_id': tripId,
  'route_preview': vibes,
  'utc_offset_minutes': (now ?? DateTime.now()).timeZoneOffset.inMinutes,
};

/// A kept-forever wrap-up with stored content — played exactly as stored.
/// Anything else (a draft, or no film yet) goes through `generate_wrap_up`.
bool isFrozenWrapUpRow(Map<String, dynamic> row) =>
    row['content'] != null && row['published_at'] != null;

/// A kept film marked by the database because its memory lost a note or a
/// photo since it was built (#684).
bool isKeptWithDeletedWords(Map<String, dynamic> row) =>
    isFrozenWrapUpRow(row) && row['words_deleted_at'] != null;

AppException _mapPostgrestException(PostgrestException e) {
  if (e.code == PostgresErrors.insufficientPrivilege) {
    return PermissionException(message: e.message);
  }
  if (e.code == PostgresErrors.moreThanOneOrNoItemsReturned) {
    return NotFoundException(message: e.message);
  }
  // Keep forever on a preview (#600).
  if (e.code == PostgresErrors.filmLocked) {
    return FilmLockedException(message: e.message);
  }
  return DatabaseException(message: e.message);
}

AppException mapFunctionException(FunctionException e) {
  final details = e.details;
  final message = details is Map && details['error'] is String
      ? details['error'] as String
      : e.reasonPhrase ?? 'Wrap-up generation failed.';
  switch (e.status) {
    case 401:
      return AuthenticationException(message: message);
    case 403
        when details is Map &&
            details['code'] == EdgeFunctions.storyniDirectorOff:
      return StoryniDirectorOffException(message: message);
    case 403:
      return PermissionException(message: message);
    case 404:
      return NotFoundException(message: message);
    case 0:
      return const NetworkException();
    default:
      return ServerException(message: message);
  }
}
