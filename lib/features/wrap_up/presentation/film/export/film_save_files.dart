import 'dart:io';

/// Save video's temporary files (#617). There is no export cache (Leo,
/// 2026-12-26): each save writes its MP4 to a folder of its own under
/// [root], and the folder goes once the video is in Photos and the sheet
/// closes. A save cut short (the app closed mid-export) leaves its folder
/// behind; [cleanUp] at the next launch removes it.
class FilmSaveFiles {
  FilmSaveFiles([Directory? root])
    : root = root ?? Directory('${Directory.systemTemp.path}/film_save');

  final Directory root;

  /// A new, empty folder with the file's path in it: `Storyni – <memory
  /// title>.mp4`. The encoder's own working files go next to it.
  Future<String> newPath(String title) async {
    final dir = Directory(
      '${root.path}/${DateTime.now().microsecondsSinceEpoch}',
    );
    await dir.create(recursive: true);
    return '${dir.path}/${fileName(title)}';
  }

  /// The video's file name, what Photos and a share sheet show.
  static String fileName(String title) {
    final clean = title
        .replaceAll(RegExp(r'[/\\:*?"<>|\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final cut = clean.length > 80 ? clean.substring(0, 80).trim() : clean;
    return cut.isEmpty ? 'Storyni.mp4' : 'Storyni – $cut.mp4';
  }

  /// Deletes the save at [path], its folder with it.
  Future<void> delete(String path) async {
    final dir = _folderOf(path);
    if (dir == null) return;
    try {
      if (dir.existsSync()) await dir.delete(recursive: true);
    } on FileSystemException {
      // Already gone; the next launch sweeps whatever is left.
    }
  }

  /// [delete], done before it returns: for a controller's dispose, which
  /// can't wait (one folder with one file, well under a millisecond).
  /// Nothing is left deleting in the background, where it raced whoever
  /// cleared the folder next (#654).
  void deleteSync(String path) {
    final dir = _folderOf(path);
    if (dir == null) return;
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Already gone; the next launch sweeps whatever is left.
    }
  }

  /// The save's own folder under [root]; null for anything else.
  Directory? _folderOf(String path) {
    final dir = File(path).parent;
    if (!dir.path.startsWith(root.path) || dir.path == root.path) return null;
    return dir;
  }

  /// Deletes every save left behind, at launch.
  Future<void> cleanUp() async {
    try {
      if (root.existsSync()) await root.delete(recursive: true);
    } on FileSystemException {
      // Nothing to sweep, or the system is clearing tmp itself.
    }
  }
}
