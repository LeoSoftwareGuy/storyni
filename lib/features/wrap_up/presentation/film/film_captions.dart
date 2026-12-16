/// Each caption once per scene (#561): two prints of one scene captioned
/// alike show it on the first only; a later one shows its place instead
/// (when that isn't shown either), else no caption. [shown]: the scene's
/// own words (a title, lines), which a print never repeats. Captions
/// compare without case, spacing or punctuation.
List<T> onceACaption<T>(
  Iterable<T> photos, {
  required String? Function(T photo) caption,
  required String? Function(T photo) place,
  required T Function(T photo, String? caption) withCaption,
  Iterable<String?> shown = const [],
}) {
  String key(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim();
  final seen = {
    for (final text in shown)
      if (text != null && text.trim().isNotEmpty) key(text),
  };
  return [
    for (final photo in photos)
      () {
        final own = caption(photo)?.trim();
        if (own == null || own.isEmpty) return photo;
        if (seen.add(key(own))) return photo;
        final where = place(photo)?.trim();
        final instead =
            where != null && where.isNotEmpty && seen.add(key(where))
            ? where
            : null;
        return withCaption(photo, instead);
      }(),
  ];
}
