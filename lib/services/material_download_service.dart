import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/study_material.dart';
import 'material_file_storage.dart';

class MaterialDownloadService {
  static const String _idsKey = 'downloaded_material_ids';
  static const String _materialPrefix = 'offline_material_';
  static const String _filePathPrefix = 'offline_material_path_';
  static const String _materialTitlePrefix = 'offline_material_title_';

  /// Format material into human-readable plain text (.txt):
  /// <Title>
  /// <Meta>
  /// 
  /// <Content>
  static String formatMaterialFileText(StudyMaterial material) {
    return '${material.title}\n${material.meta}\n\n${material.content}';
  }

  /// Parse human-readable plain text (.txt) back into StudyMaterial
  static StudyMaterial parseMaterialFileText({
    required String id,
    required String defaultCategory,
    required String rawText,
    StudyMaterial? fallbackMaterial,
  }) {
    final normalized = rawText.replaceAll('\r\n', '\n');
    final splitIndex = normalized.indexOf('\n\n');
    if (splitIndex != -1) {
      final header = normalized.substring(0, splitIndex);
      final content = normalized.substring(splitIndex + 2);
      final lines = header.split('\n');
      final title = lines.isNotEmpty && lines[0].trim().isNotEmpty
          ? lines[0].trim()
          : (fallbackMaterial?.title ?? id);
      final meta = lines.length > 1 && lines[1].trim().isNotEmpty
          ? lines[1].trim()
          : (fallbackMaterial?.meta ?? '');
      return StudyMaterial(
        id: id,
        title: title,
        category: defaultCategory.isNotEmpty
            ? defaultCategory
            : (fallbackMaterial?.category ?? 'General'),
        meta: meta,
        content: content,
      );
    } else {
      return StudyMaterial(
        id: id,
        title: fallbackMaterial?.title ?? id,
        category: defaultCategory.isNotEmpty
            ? defaultCategory
            : (fallbackMaterial?.category ?? 'General'),
        meta: fallbackMaterial?.meta ?? '',
        content: normalized,
      );
    }
  }

  /// Check whether a material is downloaded and its file actually exists
  static Future<bool> isDownloaded(String materialId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_idsKey) ?? [];
    if (!ids.contains(materialId)) {
      return false;
    }

    final path = prefs.getString('$_filePathPrefix$materialId');
    final title = prefs.getString('$_materialTitlePrefix$materialId') ?? '';
    final sanitizedFileName = sanitizeFileName(title.isNotEmpty ? title : materialId);

    final exists = await platformMaterialFileExists(title, sanitizedFileName, path);
    if (!exists) {
      // Revert status if file was deleted externally outside the app
      ids.remove(materialId);
      await prefs.setStringList(_idsKey, ids);
      await prefs.remove('$_materialPrefix$materialId');
      await prefs.remove('$_filePathPrefix$materialId');
      await prefs.remove('$_materialTitlePrefix$materialId');
      return false;
    }
    return true;
  }

  /// Save and verify a local offline copy (plus browser .txt export on web).
  static Future<void> downloadMaterial(StudyMaterial material) async {
    final sanitizedFileName = sanitizeFileName(material.title);
    final fileContent = formatMaterialFileText(material);

    final savedLocation = await platformSaveMaterialFile(
      material.title,
      sanitizedFileName,
      fileContent,
    );

    final knownPath = savedLocation.isEmpty ? null : savedLocation;
    final verified = await platformMaterialFileExists(
      material.title,
      sanitizedFileName,
      knownPath,
    );
    if (!verified) {
      throw StateError(
        'Offline copy verification failed for ${material.id}.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_idsKey) ?? [];
    if (!ids.contains(material.id)) {
      ids.add(material.id);
      await prefs.setStringList(_idsKey, ids);
    }

    if (knownPath != null) {
      await prefs.setString('$_filePathPrefix${material.id}', knownPath);
    } else {
      await prefs.remove('$_filePathPrefix${material.id}');
    }
    await prefs.setString('$_materialTitlePrefix${material.id}', material.title);
    await prefs.setString(
      '$_materialPrefix${material.id}',
      jsonEncode(material.toJson()),
    );
  }

  /// Get the saved file path / location for a downloaded material
  static Future<String?> getSavedLocation(String materialId) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('$_filePathPrefix$materialId');
    final title = prefs.getString('$_materialTitlePrefix$materialId') ?? '';
    final sanitizedFileName = sanitizeFileName(title.isNotEmpty ? title : materialId);
    return platformGetSavedLocation(title, sanitizedFileName, path);
  }

  /// Remove a downloaded material from device storage and delete the file
  static Future<void> removeDownloadedMaterial(String materialId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_idsKey) ?? [];
    ids.remove(materialId);
    await prefs.setStringList(_idsKey, ids);

    final path = prefs.getString('$_filePathPrefix$materialId');
    final title = prefs.getString('$_materialTitlePrefix$materialId') ?? '';
    final sanitizedFileName = sanitizeFileName(title.isNotEmpty ? title : materialId);

    await platformDeleteMaterialFile(title, sanitizedFileName, path);

    await prefs.remove('$_materialPrefix$materialId');
    await prefs.remove('$_filePathPrefix$materialId');
    await prefs.remove('$_materialTitlePrefix$materialId');
  }

  /// Retrieve the locally stored copy by reading and parsing the file from disk
  static Future<StudyMaterial?> getDownloadedMaterial(String materialId) async {
    final valid = await isDownloaded(materialId);
    if (!valid) return null;

    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('$_filePathPrefix$materialId');
    final title = prefs.getString('$_materialTitlePrefix$materialId') ?? '';
    final sanitizedFileName = sanitizeFileName(title.isNotEmpty ? title : materialId);

    // Read the file directly from disk
    final rawText = await platformReadMaterialFile(title, sanitizedFileName, path);

    // Retrieve cached metadata
    Map<String, dynamic>? cachedJson;
    final cachedData = prefs.getString('$_materialPrefix$materialId');
    if (cachedData != null) {
      try {
        cachedJson = jsonDecode(cachedData) as Map<String, dynamic>;
      } catch (_) {}
    }

    final fallback = cachedJson != null ? StudyMaterial.fromJson(cachedJson) : null;

    if (rawText != null) {
      return parseMaterialFileText(
        id: materialId,
        defaultCategory: fallback?.category ?? '',
        rawText: rawText,
        fallbackMaterial: fallback,
      );
    }

    return fallback;
  }

  /// Get list of all downloaded material IDs (verifying file existence for each)
  static Future<List<String>> getDownloadedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_idsKey) ?? [];
    final validIds = <String>[];
    bool dirty = false;

    for (final id in ids) {
      final path = prefs.getString('$_filePathPrefix$id');
      final title = prefs.getString('$_materialTitlePrefix$id') ?? '';
      final sanitizedFileName = sanitizeFileName(title.isNotEmpty ? title : id);
      final exists = await platformMaterialFileExists(title, sanitizedFileName, path);
      if (exists) {
        validIds.add(id);
      } else {
        dirty = true;
        await prefs.remove('$_materialPrefix$id');
        await prefs.remove('$_filePathPrefix$id');
        await prefs.remove('$_materialTitlePrefix$id');
      }
    }

    if (dirty) {
      await prefs.setStringList(_idsKey, validIds);
    }
    return validIds;
  }

  /// Clear all offline materials and delete their saved files
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_idsKey) ?? [];
    final knownPaths = <String>[];

    for (final id in ids) {
      final path = prefs.getString('$_filePathPrefix$id');
      if (path != null && path.isNotEmpty) {
        knownPaths.add(path);
      }
      await prefs.remove('$_materialPrefix$id');
      await prefs.remove('$_filePathPrefix$id');
      await prefs.remove('$_materialTitlePrefix$id');
    }
    await prefs.remove(_idsKey);

    await platformClearAllFiles(knownPaths);
  }
}
