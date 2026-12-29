/// Where a photo's small copy is stored (#672): next to the original, so
/// deleting the memory or the account takes it too.
/// `generate_wrap_up/photo_analysis.ts` has the same rule.
String smallPhotoPath(String storagePath) {
  final dot = storagePath.lastIndexOf('.');
  final isExtension = dot > storagePath.lastIndexOf('/');
  return '${isExtension ? storagePath.substring(0, dot) : storagePath}'
      '.small.jpg';
}
