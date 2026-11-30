import 'dart:io';
import 'package:path_provider/path_provider.dart';

Directory? _customStorageDir;
Directory? _resolvedDocDir;

/// Allows tests to supply an isolated storage directory.
void setCustomStorageDirectoryForTest(Directory? dir) {
  _customStorageDir = dir;
}

Future<Directory> _getStudyNestDirectory() async {
  if (_customStorageDir != null) {
    if (!_customStorageDir!.existsSync()) {
      _customStorageDir!.createSync(recursive: true);
    }
    return _customStorageDir!;
  }

  // In Flutter test environment, avoid invoking path_provider platform channel
  // which hangs waiting for a host runner.
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    final tempDir = Directory.systemTemp;
    final studyNestDir = Directory('${tempDir.path}${Platform.pathSeparator}StudyNest');
    if (!studyNestDir.existsSync()) {
      studyNestDir.createSync(recursive: true);
    }
    return studyNestDir;
  }

  if (_resolvedDocDir != null) {
    final studyNestDir = Directory('${_resolvedDocDir!.path}${Platform.pathSeparator}StudyNest');
    if (!studyNestDir.existsSync()) {
      studyNestDir.createSync(recursive: true);
    }
    return studyNestDir;
  }

  try {
    _resolvedDocDir = await getApplicationDocumentsDirectory();
    final studyNestDir = Directory('${_resolvedDocDir!.path}${Platform.pathSeparator}StudyNest');
    if (!studyNestDir.existsSync()) {
      studyNestDir.createSync(recursive: true);
    }
    return studyNestDir;
  } catch (_) {
    final tempDir = Directory.systemTemp;
    final studyNestDir = Directory('${tempDir.path}${Platform.pathSeparator}StudyNest');
    if (!studyNestDir.existsSync()) {
      studyNestDir.createSync(recursive: true);
    }
    return studyNestDir;
  }
}

Future<String> platformSaveMaterialFile(
  String title,
  String sanitizedFileName,
  String content,
) async {
  final dir = await _getStudyNestDirectory();
  final filePath = '${dir.path}${Platform.pathSeparator}$sanitizedFileName';
  final file = File(filePath);
  file.writeAsStringSync(content, flush: true);
  return file.path;
}

Future<bool> platformMaterialFileExists(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (knownPath == 'your browser Downloads folder') {
    return true;
  }
  if (knownPath != null && knownPath.isNotEmpty) {
    final file = File(knownPath);
    if (file.existsSync()) {
      return true;
    }
  }
  final dir = await _getStudyNestDirectory();
  final filePath = '${dir.path}${Platform.pathSeparator}$sanitizedFileName';
  final file = File(filePath);
  return file.existsSync();
}

Future<String?> platformReadMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (knownPath == 'your browser Downloads folder') {
    return null;
  }
  if (knownPath != null && knownPath.isNotEmpty) {
    final file = File(knownPath);
    if (file.existsSync()) {
      return file.readAsStringSync();
    }
  }
  final dir = await _getStudyNestDirectory();
  final filePath = '${dir.path}${Platform.pathSeparator}$sanitizedFileName';
  final file = File(filePath);
  if (file.existsSync()) {
    return file.readAsStringSync();
  }
  return null;
}

Future<void> platformDeleteMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (knownPath != null && knownPath.isNotEmpty) {
    final file = File(knownPath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
  final dir = await _getStudyNestDirectory();
  final filePath = '${dir.path}${Platform.pathSeparator}$sanitizedFileName';
  final file = File(filePath);
  if (file.existsSync()) {
    file.deleteSync();
  }
}

Future<void> platformClearAllFiles(List<String> knownPaths) async {
  for (final path in knownPaths) {
    try {
      final file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {}
  }
  try {
    final dir = await _getStudyNestDirectory();
    if (dir.existsSync()) {
      final entities = dir.listSync();
      for (final entity in entities) {
        if (entity is File && entity.path.endsWith('.txt')) {
          entity.deleteSync();
        }
      }
    }
  } catch (_) {}
}

Future<String?> platformGetSavedLocation(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (knownPath == 'your browser Downloads folder') {
    return 'your browser Downloads folder';
  }
  if (knownPath != null && knownPath.isNotEmpty) {
    final file = File(knownPath);
    if (file.existsSync()) {
      return file.path;
    }
  }
  final dir = await _getStudyNestDirectory();
  final filePath = '${dir.path}${Platform.pathSeparator}$sanitizedFileName';
  final file = File(filePath);
  if (file.existsSync()) {
    return file.path;
  }
  return null;
}
