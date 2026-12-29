import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/planned_reminder_entity.dart';
import 'bonus_notification_copy.dart';
import 'bonus_notification_local_data_source.dart';

const _androidChannelId = 'bonus_tasks';

/// The memory reminder plan (#307) takes ids `_planBaseId + index`; there
/// is only ever one memory's plan at a time. The fixed morning/evening ids
/// from #65 are still cancelled on every replace, so a reminder scheduled
/// by an older build can't linger. Arrival ids are derived per-trip (2000+)
/// so scheduling a new one on edit naturally replaces the previous one.
const _legacyMorningId = 1001;
const _legacyEveningId = 1002;
const _planBaseId = 1100;
const _planMaxSize = 100;

bool _isPlanId(int id) =>
    id == _legacyMorningId ||
    id == _legacyEveningId ||
    (id >= _planBaseId && id < _planBaseId + _planMaxSize);

/// The `timezone` package's bundled data only carries canonical IANA zone
/// names, not the legacy aliases some devices still report (e.g. Android's
/// `getLocalTimezone()` returning the pre-2022 "Europe/Kiev" for what
/// tzdata renamed to "Europe/Kyiv"). A handful of the aliases most likely
/// to actually show up in the wild, tried before giving up to UTC.
const _legacyZoneAliases = {
  'Europe/Kiev': 'Europe/Kyiv',
  'Asia/Calcutta': 'Asia/Kolkata',
  'Asia/Saigon': 'Asia/Ho_Chi_Minh',
  'Asia/Rangoon': 'Asia/Yangon',
};

/// Resolves [zoneName] against the loaded tzdata, retrying with a known
/// legacy alias (see [_legacyZoneAliases]) before letting the lookup throw
/// and the caller fall back to UTC. A standalone top-level function (rather
/// than a private class method) so it's directly unit-testable, mirroring
/// `BonusTrayDraw`'s pure-function shape (#64).
tz.Location resolveTimezoneLocation(String zoneName) {
  try {
    return tz.getLocation(zoneName);
  } catch (_) {
    final alias = _legacyZoneAliases[zoneName];
    if (alias == null) rethrow;
    return tz.getLocation(alias);
  }
}

class FlutterLocalNotificationsDataSource
    implements BonusNotificationLocalDataSource {
  /// [copy] is read on every schedule, so each reminder is written in the
  /// UI language of that moment (#252).
  FlutterLocalNotificationsDataSource({
    required BonusNotificationCopy Function() copy,
  }) : _copy = copy;

  final BonusNotificationCopy Function() _copy;
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<void> init({required void Function(String? payload) onTap}) async {
    tz.initializeTimeZones();
    try {
      final localZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(resolveTimezoneLocation(localZone.identifier));
    } catch (e) {
      debugPrint('Falling back to UTC for bonus notifications: $e');
    }

    // Must be a `drawable`, not the `mipmap` launcher icon — the plugin
    // looks up Resources.getIdentifier(name, "drawable", ...) and silently
    // resolves to 0 otherwise, which crashes the whole app the moment a
    // notification actually fires (issue #79).
    const androidSettings = AndroidInitializationSettings(
      'ic_stat_notification',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      onTap(launchDetails?.notificationResponse?.payload);
    }
  }

  @override
  Future<bool> hasPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final options = await ios?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return true;
  }

  @override
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  @override
  Future<void> replaceReminders(List<PlannedReminderEntity> reminders) async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (_isPlanId(request.id)) await _plugin.cancel(id: request.id);
    }
    final copy = _copy();
    for (final (index, reminder) in reminders.take(_planMaxSize).indexed) {
      final text = copy.forReminder(reminder);
      await _schedule(
        id: _planBaseId + index,
        fireAt: reminder.fireAt,
        payload: reminder.payload,
        title: text.title,
        body: text.body,
        copy: copy,
      );
    }
  }

  @override
  Future<void> scheduleArrival({
    required DateTime fireAt,
    required String tripId,
  }) {
    final copy = _copy();
    return _schedule(
      id: _arrivalId(tripId),
      fireAt: fireAt,
      payload: tripId,
      title: copy.arrivalTitle,
      body: copy.arrivalBody,
      copy: copy,
    );
  }

  @override
  Future<void> cancelArrival(String tripId) =>
      _plugin.cancel(id: _arrivalId(tripId));

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  Future<void> _schedule({
    required int id,
    required DateTime fireAt,
    required String payload,
    required String title,
    required String body,
    required BonusNotificationCopy copy,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
      title: title,
      body: body,
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          // Android renames an existing channel when these change.
          copy.channelName,
          channelDescription: copy.channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  /// djb2 over the trip id, folded into a small positive range that can't
  /// collide with the plan ids.
  int _arrivalId(String tripId) {
    var hash = 5381;
    for (final unit in tripId.codeUnits) {
      hash = (hash * 33 + unit) & 0x7fffffff;
    }
    return 2000 + (hash % 100000);
  }
}
