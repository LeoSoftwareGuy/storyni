import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/sky_time_picker/sky_time_picker.dart';
import '../../journal/domain/note_time.dart';
import '../../journal/presentation/controllers/journal_state.dart';
import '../domain/entities/photo_entity.dart';
import 'mutations/photo_mutations.dart';

/// "Edit time" on a photo (#483, #577), as on a note (#468): opens the
/// shared sky-dial picker (#515); on Done the photo happened on its own
/// Journal day at that time, at the offset of that day's other photos. An
/// "added later" photo then takes its place in the day.
///
/// Completes when the picker closed without a change or the time saved;
/// throws what [runSetPhotoTime] throws when the save fails.
Future<void> editPhotoTime(
  BuildContext context,
  WidgetRef ref, {
  required String tripId,
  required PhotoEntity photo,
  required JournalState state,
}) async {
  final day = photo.dayDate;
  if (day == null) return;
  final local = photo.localTime;
  final result = await showSkyTimePicker(
    context,
    use: TimePickerUse.photo,
    initial: photo.isAddedLater
        ? const TimeOfDay(hour: 12, minute: 0)
        : TimeOfDay(hour: local.hour, minute: local.minute),
    itemTitle: photo.caption,
  );
  final picked = result?.time;
  if (picked == null || !context.mounted) return;
  final offset = noteOffsetForDay(
    day: day,
    photos: [
      for (final p in state.photos)
        if (p.id != photo.id && !p.isAddedLater) p,
    ],
    zone: state.trip.timeZone,
    fallbackMinutes: DateTime.now().timeZoneOffset.inMinutes,
  );
  await runSetPhotoTime(
    ref: ref,
    tripId: tripId,
    photoId: photo.id,
    takenAt: noteInstantOn(
      day: day,
      hour: picked.hour,
      minute: picked.minute,
      offsetMinutes: offset,
    ),
    utcOffsetMinutes: offset,
  );
}
