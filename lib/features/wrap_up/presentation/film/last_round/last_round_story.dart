import 'package:equatable/equatable.dart';

import '../scene_variety.dart';

/// One row of "Tonight's specials" (#476): a quest with a time, ticked if
/// it was done.
class LrSpecial extends Equatable {
  const LrSpecial({required this.time, required this.item, this.done = false});

  /// 'HH:MM'.
  final String time;

  /// The quest's title, in the user's words (shown in capitals).
  final String item;
  final bool done;

  @override
  List<Object?> get props => [time, item, done];
}

/// One photo of the night: its id, when it was taken and the user's
/// caption.
class LrPhoto extends Equatable {
  const LrPhoto({
    required this.id,
    required this.takenAt,
    this.caption,
    this.captionHidden = false,
  });

  final String id;

  /// 'HH:MM', on the clock of where it was taken (#461).
  final String takenAt;

  /// The user's caption, shown instead of the time; null = none.
  final String? caption;

  /// The photo has a caption it doesn't show here. A captioned photo
  /// never shows its time instead (#456).
  final bool captionHidden;

  /// Whether the user captioned it, shown or not.
  bool get captioned => captionHidden || (caption?.trim().isNotEmpty ?? false);

  /// What labels the photo: its caption, else its time; null for a
  /// captioned photo whose caption isn't shown here (captions over times).
  String? get label {
    final c = caption?.trim();
    if (c != null && c.isNotEmpty) return c;
    return captioned ? null : takenAt;
  }

  @override
  List<Object?> get props => [id, takenAt, caption, captionHidden];
}

/// The block types that follow a chapter's card (#476).
enum LrMomentType {
  /// Two prints taped one above the other, an arrow from the first to the
  /// second: "and then".
  taped(8),

  /// 2–4 prints tossed onto the table in front of the wall.
  pile(8),

  /// 3–8 prints in a row sliding past, their times circled in turn: the
  /// karaoke timeline.
  strip(12),

  /// The night's peak: 3–6 prints doodled on, under "Last orders".
  lastOrders(8);

  const LrMomentType(this.beats);

  /// The type's length in beats.
  final int beats;
}

/// A block that shows a few of a chapter's photos after its card.
sealed class LrMoment extends Equatable {
  // Not const: the moments assert their photo counts.
  // ignore: prefer_const_constructors_in_immutables
  LrMoment(this.photos);

  final List<LrPhoto> photos;

  LrMomentType get type;

  @override
  List<Object?> get props => [type, photos];
}

class LrTaped extends LrMoment {
  LrTaped(super.photos) : assert(photos.length == 2, 'taped: 2 photos');

  @override
  LrMomentType get type => LrMomentType.taped;
}

class LrPile extends LrMoment {
  LrPile(super.photos)
    : assert(photos.length >= 2 && photos.length <= 4, 'pile: 2–4 photos');

  @override
  LrMomentType get type => LrMomentType.pile;
}

class LrStrip extends LrMoment {
  LrStrip(super.photos)
    : assert(photos.length >= 3 && photos.length <= 8, 'strip: 3–8 photos');

  @override
  LrMomentType get type => LrMomentType.strip;
}

class LrLastOrders extends LrMoment {
  LrLastOrders(super.photos)
    : assert(
        photos.length >= 3 && photos.length <= 6,
        'last orders: 3–6 photos',
      );

  @override
  LrMomentType get type => LrMomentType.lastOrders;
}

/// How a chapter's card looks: a chalkboard over a contact sheet, or the
/// wall of shame (a corkboard of pinned prints).
enum LrCardKind { chalkboard, wall }

/// One chapter of the night: a stretch of time (often one bar) with its
/// photos.
class LrChapter extends Equatable {
  LrChapter({
    required this.title,
    required this.from,
    required this.to,
    required this.photos,
    this.moments = const [],
    this.line,
    List<LrPhoto>? cardPhotos,
    this.kind,
    this.zooms,
  }) : cardPhotos = cardPhotos == null || cardPhotos.isEmpty
           ? photos
           : cardPhotos,
       assert(photos.isNotEmpty, 'a chapter has photos'),
       assert(moments.length <= 2, 'a chapter has 0–2 moments'),
       assert(zooms == null || zooms >= 1, 'a card zooms at least once');

  /// The place or what happened, e.g. "The Anchor" (shown in capitals on
  /// the receipt tab, and as the strip's chalk heading).
  final String title;

  /// 'HH:MM'.
  final String from;
  final String to;

  /// Every photo of the chapter, in time order.
  final List<LrPhoto> photos;

  /// What the card shows (its contact sheet or wall), in order: its own
  /// photos, else all of [photos].
  final List<LrPhoto> cardPhotos;

  /// The user's words typed on the card's caption band; none → no band.
  final String? line;

  /// The 0–2 blocks after the card, in order.
  final List<LrMoment> moments;

  /// The card's look; null = the film's rule ([LastRoundStory.cardKindOf]).
  final LrCardKind? kind;

  /// The most zooms its card plays (a film that runs long plays fewer);
  /// null = up to 3, one per print.
  final int? zooms;

  @override
  List<Object?> get props => [
    title,
    from,
    to,
    photos,
    cardPhotos,
    line,
    moments,
    kind,
    zooms,
  ];
}

/// The note typed on a receipt: the user's own words.
class LrNote extends Equatable {
  const LrNote({
    required this.text,
    required this.number,
    this.time,
    this.photo,
    this.afterChapter,
  });

  /// The note as the user wrote it; their line breaks are kept.
  final String text;

  /// Its place among the memory's notes, from 1: the heading's "NOTE 04".
  final int number;

  /// 'HH:MM', when it was written; none → the heading is just the number.
  final String? time;

  /// The print taped above the receipt; none → no print.
  final LrPhoto? photo;

  /// The chapter (from 0) it plays after; null = the film picks (never 3
  /// scenes of one kind in a row), else before the Finale.
  final int? afterChapter;

  @override
  List<Object?> get props => [text, number, time, photo, afterChapter];
}

/// The ending receipt's numbers.
class LrTotals extends Equatable {
  const LrTotals({
    required this.places,
    required this.photos,
    required this.notes,
    required this.hoursOut,
  });

  final int places;
  final int photos;
  final int notes;
  final int hoursOut;

  @override
  List<Object?> get props => [places, photos, notes, hoursOut];
}

/// What the Last Round film shows of one memory (#476). The content side
/// (the companion issue) builds it from `content.last_round`; until then
/// the preview and the tests play [LastRoundFixtures].
class LastRoundStory extends Equatable {
  LastRoundStory({
    required this.title,
    required this.date,
    required this.chapters,
    this.specials = const [],
    this.note,
    this.firstName,
    this.headline,
    this.quote,
    this.totals,
    this.finalePhotoIds = const [],
  }) : assert(chapters.isNotEmpty && chapters.length <= 5, '1–5 chapters');

  /// The memory's title, e.g. "Friday Drinks".
  final String title;

  /// The night it started: the coaster's 'FRI 13 NOV'.
  final DateTime date;

  /// The memory's quests with times, in order; none → no Specials scene.
  final List<LrSpecial> specials;

  /// 1–5.
  final List<LrChapter> chapters;

  /// The note typed on a receipt; none → no Note scene.
  final LrNote? note;

  /// Signs the note and the ending (`— Leo`, `Leo · Nov 2026`).
  final String? firstName;

  /// The Finale's headline; none → "One more round".
  final String? headline;

  /// The ending receipt's quote, the user's own words; none → no quote.
  final String? quote;

  /// The ending receipt's numbers; none → counted from the story.
  final LrTotals? totals;

  /// The photos the Finale's balloon is made of; empty → all of them.
  final List<String> finalePhotoIds;

  bool get hasSpecials => specials.isNotEmpty;

  /// The photos of the chapters before chapter [i], in order (the wall of
  /// shame fills its rows with them).
  List<LrPhoto> earlierPhotos(int i) => [
    for (final c in chapters.take(i)) ...c.photos,
  ];

  /// Every photo of the night, in order, each once.
  List<LrPhoto> get allPhotos {
    final seen = <String>{};
    return [
      for (final c in chapters)
        for (final p in c.photos)
          if (seen.add(p.id)) p,
    ];
  }

  /// When the night started: the first chapter's start.
  String get startTime => chapters.first.from;

  /// What the Finale's balloon shows, in order: [finalePhotoIds] that are
  /// photos of the night, else every photo.
  List<String> get finaleIds {
    final all = [for (final p in allPhotos) p.id];
    final known = all.toSet();
    final own = [
      for (final id in finalePhotoIds)
        if (known.contains(id)) id,
    ];
    return own.isNotEmpty ? own : all;
  }

  /// The card look of chapter [i]: its own, else a chalkboard for the
  /// first and the last chapter (the reference: board, wall, board); a
  /// chapter between takes the less used of the wall of shame (it needs 4
  /// photos to look like one) and the chalkboard, never the card before
  /// it while the other fits — the wall on a tie (#503, variety first).
  LrCardKind cardKindOf(int i) => cardKinds[i].type;

  /// Every chapter's card look, and why (#503, Plan inspector).
  List<VariedPick<LrCardKind>> get cardKinds {
    final out = <VariedPick<LrCardKind>>[];
    for (final (i, c) in chapters.indexed) {
      final shown = [for (final p in out) p.type];
      if (c.kind case final kind?) {
        out.add((type: kind, fits: [kind], why: 'its own look'));
      } else if (i == 0 || i == chapters.length - 1) {
        out.add((
          type: LrCardKind.chalkboard,
          fits: const [LrCardKind.chalkboard],
          why: i == 0
              ? 'the first chapter: a chalkboard'
              : 'the last '
                    'chapter: a chalkboard',
        ));
      } else {
        out.add(
          SceneVariety.pick(
            c.cardPhotos.length >= 4
                ? const [LrCardKind.wall, LrCardKind.chalkboard]
                : const [LrCardKind.chalkboard],
            shown,
            prev: shown.last,
          ),
        );
      }
    }
    return out;
  }

  /// [totals], or what the story itself has.
  LrTotals get endTotals =>
      totals ??
      LrTotals(
        places: {for (final c in chapters) c.title.trim().toLowerCase()}.length,
        photos: allPhotos.length,
        notes: note == null ? 0 : 1,
        hoursOut: _hours(startTime, chapters.last.to),
      );

  static int _hours(String from, String to) {
    int minutes(String hhmm) {
      final parts = hhmm.split(':');
      if (parts.length != 2) return 0;
      return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
    }

    var span = minutes(to) - minutes(from);
    if (span < 0) span += 24 * 60;
    return (span / 60).round().clamp(1, 24);
  }

  @override
  List<Object?> get props => [
    title,
    date,
    specials,
    chapters,
    note,
    firstName,
    headline,
    quote,
    totals,
    finalePhotoIds,
  ];
}

/// The reference night (the MP4 in docs/design/last-round/) and the
/// shapes the acceptance asks for, for the debug preview and the tests.
abstract final class LastRoundFixtures {
  /// [count] photos `'$prefix-1'…`, taken evenly from [from] (minutes
  /// after midnight, may pass 24 h) over [minutes].
  static List<LrPhoto> photos(
    String prefix,
    int count, {
    required int from,
    required int minutes,
  }) => [
    for (var i = 0; i < count; i++)
      LrPhoto(
        id: '$prefix-${i + 1}',
        takenAt: clock(
          from + (count == 1 ? 0 : minutes * i ~/ (count - 1)),
        ),
      ),
  ];

  /// [minutes] after midnight as 'HH:MM'.
  static String clock(int minutes) {
    final m = minutes % (24 * 60);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(m ~/ 60)}:${two(m % 60)}';
  }

  static LastRoundStory _reference({required bool russian}) {
    final ch1 = photos('ch1', 18, from: 19 * 60 + 10, minutes: 110);
    final ch2 = photos('ch2', 32, from: 21 * 60, minutes: 90);
    final ch3 = photos('ch3', 24, from: 22 * 60 + 30, minutes: 130);
    return LastRoundStory(
      title: russian ? 'Пятничные посиделки' : 'Friday Drinks',
      date: DateTime(2026, 11, 13),
      firstName: russian ? 'Лео' : 'Leo',
      quote: russian ? 'Всё равно спели.' : 'Sang anyway.',
      totals: const LrTotals(places: 3, photos: 45, notes: 6, hoursOut: 5),
      specials: russian
          ? const [
              LrSpecial(time: '19:00', item: 'Пиво в «Якоре»', done: true),
              LrSpecial(time: '21:00', item: 'Запись на караоке', done: true),
              LrSpecial(time: '22:30', item: 'Танцы на столах', done: true),
              LrSpecial(time: '00:00', item: 'За шавермой'),
              LrSpecial(time: '01:00', item: 'Домой пешком'),
            ]
          : const [
              LrSpecial(time: '19:00', item: 'Pints at The Anchor', done: true),
              LrSpecial(time: '21:00', item: 'Karaoke sign-up', done: true),
              LrSpecial(time: '22:30', item: 'Dance on tables', done: true),
              LrSpecial(time: '00:00', item: 'Kebab run'),
              LrSpecial(time: '01:00', item: 'Walk home'),
            ],
      chapters: [
        LrChapter(
          title: russian ? '«Якорь»' : 'The Anchor',
          from: '19:10',
          to: '21:00',
          photos: ch1,
          cardPhotos: ch1.sublist(0, 12),
          line: russian
              ? 'Очередь к бару. Оно того стоило.'
              : 'Queue at the bar. Worth it.',
          moments: [
            LrTaped([ch1[12], ch1[13]]),
            LrPile(ch1.sublist(14, 18)),
          ],
        ),
        LrChapter(
          title: russian ? 'Караоке' : 'Karaoke',
          from: '21:00',
          to: '22:30',
          photos: ch2,
          cardPhotos: ch2.sublist(0, 24),
          moments: [LrStrip(ch2.sublist(24, 32))],
        ),
        LrChapter(
          title: russian ? 'Последний заказ' : 'Last orders',
          from: '22:30',
          to: '00:40',
          photos: ch3,
          cardPhotos: ch3.sublist(0, 18),
          line: russian
              ? 'Зоя потеряла куртку. Нашла друга.'
              : 'Zoe lost her coat. Found a friend.',
          moments: [LrLastOrders(ch3.sublist(18, 24))],
        ),
      ],
      note: LrNote(
        text: russian
            ? 'Нас выгнали с караоке. Всё равно спели. Лучший вечер года.'
            : 'Got kicked out of karaoke. Sang anyway. Best night of the year.',
        number: 4,
        time: '22:31',
        photo: ch2[10],
      ),
    );
  }

  static final reference = _reference(russian: false);
  static final referenceRu = _reference(russian: true);

  /// A night of [chapters] chapters and about [photoCount] photos, with
  /// moments that fit what each chapter has: for the shape tests.
  static LastRoundStory night({
    required int chapters,
    required int photoCount,
    bool specials = true,
    bool note = true,
    bool mixed = false,
    bool captions = false,
  }) {
    final per = (photoCount / chapters).floor();
    final list = <LrChapter>[];
    var start = 18 * 60;
    for (var i = 0; i < chapters; i++) {
      final count = i == chapters - 1 ? photoCount - per * (chapters - 1) : per;
      final raw = photos('n${i + 1}', count, from: start, minutes: 50);
      final ps = [
        for (final (k, p) in raw.indexed)
          captions && k.isEven
              ? LrPhoto(
                  id: p.id,
                  takenAt: p.takenAt,
                  caption: mixed && k % 4 == 0
                      ? 'Тост за Зою'
                      : 'Toast for Zoe at the bar',
                )
              : p,
      ];
      list.add(
        LrChapter(
          title: mixed && i.isOdd ? 'Бар «Луна»' : 'Bar ${i + 1}',
          from: clock(start),
          to: clock(start + 60),
          photos: ps,
          line: i.isEven
              ? (mixed ? 'Первый тост — за нас.' : 'First toast, to us.')
              : null,
          moments: _momentsFor(ps, i, chapters),
        ),
      );
      start += 60;
    }
    return LastRoundStory(
      title: mixed ? 'Вечер с Zoe' : 'Bar crawl',
      date: DateTime(2026, 11, 13),
      chapters: list,
      firstName: 'Leo',
      specials: specials
          ? const [
              LrSpecial(time: '18:00', item: 'Meet at the station', done: true),
              LrSpecial(time: '20:00', item: 'Quiz night'),
            ]
          : const [],
      note: note
          ? LrNote(
              text: mixed
                  ? 'Zoe выиграла квиз. We sang until close.'
                  : 'Zoe won the quiz. We sang until close.',
              number: 1,
            )
          : null,
    );
  }

  /// The moments a fixture chapter of [ps] gets: what its photos allow,
  /// leaving at least one for the card.
  static List<LrMoment> _momentsFor(List<LrPhoto> ps, int i, int count) {
    if (ps.length < 4) return const [];
    final spare = ps.sublist(ps.length ~/ 2);
    final pick = i == count - 1 ? 3 : i % 3;
    return switch (pick) {
      0 when spare.length >= 2 => [LrTaped(spare.sublist(0, 2))],
      1 when spare.length >= 3 => [
        LrStrip(spare.sublist(0, spare.length.clamp(3, 8))),
      ],
      2 when spare.length >= 2 => [
        LrPile(spare.sublist(0, spare.length.clamp(2, 4))),
      ],
      3 when spare.length >= 3 => [
        LrLastOrders(spare.sublist(0, spare.length.clamp(3, 6))),
      ],
      _ => const [],
    };
  }

  /// Every photo id in [story], in order.
  static Iterable<String> photoIds(LastRoundStory story) => {
    for (final c in story.chapters) ...[
      for (final p in c.photos) p.id,
      for (final p in c.cardPhotos) p.id,
      for (final m in c.moments)
        for (final p in m.photos) p.id,
    ],
    ?story.note?.photo?.id,
  };
}
