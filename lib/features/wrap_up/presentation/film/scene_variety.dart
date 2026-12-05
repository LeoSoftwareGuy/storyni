/// One choice of a scene type (#503): what played, what fitted, and why.
typedef VariedPick<T> = ({T type, List<T> fits, String why});

/// Variety first (#503), for every film: where a group of photos fits
/// several scene types, the film plays the one it has used least so far,
/// so it shows each fitting type once before it repeats one. Ties go to
/// the template's preference (the order of `fits`). The server's films
/// choose the same way (`scene_variety.ts`).
abstract final class SceneVariety {
  /// The least used of [fits] (preference order) by the types in [shown]:
  /// what the film plays so far. [prev] (the scene before) is skipped
  /// while another type fits.
  static VariedPick<T> pick<T extends Enum>(
    List<T> fits,
    List<T> shown, {
    T? prev,
  }) {
    assert(fits.isNotEmpty, 'nothing fits');
    int count(T t) => shown.where((s) => s == t).length;
    final pool = fits.length > 1 && fits.any((t) => t != prev)
        ? [
            for (final t in fits)
              if (t != prev) t,
          ]
        : [...fits];
    final sorted = [...pool]
      ..sort((a, b) {
        final byCount = count(a) - count(b);
        return byCount != 0 ? byCount : fits.indexOf(a) - fits.indexOf(b);
      });
    final type = sorted.first;
    return (type: type, fits: [...fits], why: _why(type, fits, count, prev));
  }

  static String _why<T extends Enum>(
    T type,
    List<T> fits,
    int Function(T) count,
    T? prev,
  ) {
    if (fits.length == 1) return 'only ${type.name} fits';
    final tally = [for (final t in fits) '${t.name} ${count(t)}'].join(', ');
    final least = fits.map(count).reduce((a, b) => a < b ? a : b);
    final ties = fits.where((t) => count(t) == count(type)).length;
    final reason =
        prev != null &&
            fits.contains(prev) &&
            prev != type &&
            count(prev) <= count(type)
        ? 'not ${prev.name} twice in a row'
        : count(type) > least
        ? 'the least used would repeat the scene before'
        : ties > 1
        ? "least used; the template's preference on a tie"
        : count(type) == 0
        ? 'not used yet'
        : 'least used';
    return 'fits ${fits.map((t) => t.name).join('/')} (used: $tally) → '
        '${type.name}: $reason';
  }
}
