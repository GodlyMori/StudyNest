/// Platform stub for material file storage.
Future<String> platformSaveMaterialFile(
  String title,
  String sanitizedFileName,
  String content,
) async {
  return 'StudyNest/$sanitizedFileName';
}

Future<bool> platformMaterialFileExists(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  return true;
}

Future<String?> platformReadMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  return null;
}

Future<void> platformDeleteMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {}

Future<void> platformClearAllFiles(List<String> knownPaths) async {}

Future<String?> platformGetSavedLocation(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  return knownPath ?? 'StudyNest/$sanitizedFileName';
}
