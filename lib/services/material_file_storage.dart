export 'material_file_storage_stub.dart'
    if (dart.library.io) 'material_file_storage_io.dart'
    if (dart.library.html) 'material_file_storage_web.dart';

String sanitizeFileName(String title) {
  final cleaned = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
  final base = cleaned.isEmpty ? 'material' : cleaned;
  return '$base.txt';
}
