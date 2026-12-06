// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;

final Map<String, String> _webFileStorage = {};

Future<String> platformSaveMaterialFile(
  String title,
  String sanitizedFileName,
  String content,
) async {
  _webFileStorage[sanitizedFileName] = content;
  try {
    html.window.localStorage['studynest_file_$sanitizedFileName'] = content;
  } catch (_) {}

  try {
    final blob = html.Blob([content], 'text/plain;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', sanitizedFileName)
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
  } catch (_) {}

  final verified = await platformMaterialFileExists(title, sanitizedFileName, null);
  if (!verified) {
    throw StateError('Failed to store offline copy in browser storage.');
  }

  return '';
}

Future<bool> platformMaterialFileExists(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (_webFileStorage.containsKey(sanitizedFileName)) {
    return true;
  }
  try {
    return html.window.localStorage.containsKey('studynest_file_$sanitizedFileName');
  } catch (_) {
    return false;
  }
}

Future<String?> platformReadMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  if (_webFileStorage.containsKey(sanitizedFileName)) {
    return _webFileStorage[sanitizedFileName];
  }
  try {
    return html.window.localStorage['studynest_file_$sanitizedFileName'];
  } catch (_) {
    return null;
  }
}

Future<void> platformDeleteMaterialFile(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  _webFileStorage.remove(sanitizedFileName);
  try {
    html.window.localStorage.remove('studynest_file_$sanitizedFileName');
  } catch (_) {}
}

Future<void> platformClearAllFiles(List<String> knownPaths) async {
  _webFileStorage.clear();
  try {
    final keysToRemove = html.window.localStorage.keys
        .where((k) => k.startsWith('studynest_file_'))
        .toList();
    for (final k in keysToRemove) {
      html.window.localStorage.remove(k);
    }
  } catch (_) {}
}

Future<String?> platformGetSavedLocation(
  String title,
  String sanitizedFileName,
  String? knownPath,
) async {
  return null;
}
