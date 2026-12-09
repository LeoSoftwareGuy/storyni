import '../../l10n/context_l10n.dart';
import 'time_minutes.dart';

/// The words for [period], shared by the period line and the dial's
/// screen-reader value.
String periodLabel(AppLocalizations l10n, TimePeriod period) =>
    switch (period) {
      TimePeriod.dawn => l10n.timePicker_periodDawn,
      TimePeriod.morning => l10n.timePicker_periodMorning,
      TimePeriod.midday => l10n.timePicker_periodMidday,
      TimePeriod.afternoon => l10n.timePicker_periodAfternoon,
      TimePeriod.goldenHour => l10n.timePicker_periodGoldenHour,
      TimePeriod.night => l10n.timePicker_periodNight,
    };
