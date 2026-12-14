import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

enum PdfExtractionError {
  fileTooLarge,
  unreadable,
}

/// Result of extracting readable text from a PDF byte buffer.
class PdfExtractionResult {
  final bool isSuccess;
  final String text;
  final int? pageCount;
  final bool wasTruncated;
  final PdfExtractionError? error;
  final String? errorMessage;

  const PdfExtractionResult._({
    required this.isSuccess,
    this.text = '',
    this.pageCount,
    this.wasTruncated = false,
    this.error,
    this.errorMessage,
  });

  factory PdfExtractionResult.success({
    required String text,
    int? pageCount,
    bool wasTruncated = false,
  }) {
    return PdfExtractionResult._(
      isSuccess: true,
      text: text,
      pageCount: pageCount,
      wasTruncated: wasTruncated,
    );
  }

  factory PdfExtractionResult.failure({
    required PdfExtractionError error,
    required String message,
  }) {
    return PdfExtractionResult._(
      isSuccess: false,
      error: error,
      errorMessage: message,
    );
  }
}

/// Minimal pure-Dart, web-safe PDF text extractor for text-based lesson PDFs.
///
/// Supports uncompressed and FlateDecode / ASCIIHexDecode content streams,
/// `Tj`/`TJ`/`'`/`"` text operators, WinAnsiEncoding, and ToUnicode CMaps
/// commonly emitted by Word, Google Docs, Chrome, and LaTeX exports.
class PdfTextExtractor {
  PdfTextExtractor._();

  static const int maxPdfBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxExtractedChars = 60000;

  static const String unreadableMessage =
      'We could not read text from this PDF. Scanned or image-only PDFs are not supported yet — try a text-based lesson PDF.';
  static const String fileTooLargeMessage =
      'This PDF is larger than 10 MB. Try a smaller lesson PDF.';

  static final RegExp _pdfHeaderRegex = RegExp(r'%PDF-\d\.\d');
  static final RegExp _pageObjectRegex = RegExp(r'/Type\s*/Page(?![a-zA-Z])');
  static final RegExp _wordCheckRegex = RegExp(r'[A-Za-z]{2,}');

  /// Extracts readable text from raw [bytes] without crashing on malformed input.
  static PdfExtractionResult extract(Uint8List bytes) {
    if (bytes.length > maxPdfBytes) {
      return PdfExtractionResult.failure(
        error: PdfExtractionError.fileTooLarge,
        message: fileTooLargeMessage,
      );
    }

    if (bytes.length < 8) {
      return PdfExtractionResult.failure(
        error: PdfExtractionError.unreadable,
        message: unreadableMessage,
      );
    }

    final headerProbeLen = bytes.length < 1024 ? bytes.length : 1024;
    final headerProbe = latin1.decode(bytes.sublist(0, headerProbeLen), allowInvalid: true);
    if (!_pdfHeaderRegex.hasMatch(headerProbe)) {
      return PdfExtractionResult.failure(
        error: PdfExtractionError.unreadable,
        message: unreadableMessage,
      );
    }

    try {
      final rawLatin = latin1.decode(bytes, allowInvalid: true);
      if (_hasEncryptionDictionary(rawLatin)) {
        return PdfExtractionResult.failure(
          error: PdfExtractionError.unreadable,
          message: unreadableMessage,
        );
      }

      final pageMatches = _pageObjectRegex.allMatches(rawLatin).length;
      final pageCount = pageMatches > 0 ? pageMatches : null;

      final streams = _extractStreams(bytes, rawLatin);
      if (streams.isEmpty) {
        return PdfExtractionResult.failure(
          error: PdfExtractionError.unreadable,
          message: unreadableMessage,
        );
      }

      // Parse all ToUnicode CMaps first so content-stream text operators can
      // map glyph codes back to Unicode characters.
      final cmapByObjId = <int, _ToUnicodeCMap>{};
      final combinedCmap = _ToUnicodeCMap();
      for (final stream in streams) {
        final decoded = _decodeStreamBytes(stream);
        if (decoded == null) continue;
        final text = latin1.decode(decoded, allowInvalid: true);
        if (text.contains('beginbfchar') || text.contains('beginbfrange')) {
          final parsed = _ToUnicodeCMap.parse(text);
          if (parsed.isNotEmpty) {
            combinedCmap.merge(parsed);
            if (stream.objId != null) {
              cmapByObjId[stream.objId!] = parsed;
            }
          }
        }
      }

      final fontToCmap = _mapFontNamesToCmaps(rawLatin, cmapByObjId);

      // Extract text from every content stream carrying text operators.
      final buffer = StringBuffer();
      for (final stream in streams) {
        if (stream.dictionary.contains('/Subtype/Image') ||
            stream.dictionary.contains('/Subtype /Image')) {
          continue;
        }
        final decoded = _decodeStreamBytes(stream);
        if (decoded == null) continue;
        final content = latin1.decode(decoded, allowInvalid: true);
        if (!_looksLikeTextContentStream(content)) continue;

        final extracted = _parseContentStreamText(
          content,
          fontToCmap: fontToCmap,
          fallbackCmap: combinedCmap,
        );
        if (extracted.trim().isNotEmpty) {
          if (buffer.isNotEmpty) {
            buffer.writeln();
          }
          buffer.write(extracted);
          if (buffer.length >= maxExtractedChars + 2000) {
            break;
          }
        }
      }

      final normalized = _normalizeExtractedText(buffer.toString());
      final wordCount = _wordCheckRegex.allMatches(normalized).length;
      if (normalized.isEmpty || wordCount < 15) {
        return PdfExtractionResult.failure(
          error: PdfExtractionError.unreadable,
          message: unreadableMessage,
        );
      }

      var finalText = normalized;
      var truncated = false;
      if (finalText.length > maxExtractedChars) {
        finalText = finalText.substring(0, maxExtractedChars);
        truncated = true;
      }

      return PdfExtractionResult.success(
        text: finalText,
        pageCount: pageCount,
        wasTruncated: truncated,
      );
    } catch (_) {
      return PdfExtractionResult.failure(
        error: PdfExtractionError.unreadable,
        message: unreadableMessage,
      );
    }
  }

  static bool _hasEncryptionDictionary(String rawLatin) {
    return RegExp(r'/Encrypt\s+(\d+\s+\d+\s+R|<<)').hasMatch(rawLatin);
  }

  static bool _looksLikeTextContentStream(String content) {
    if (content.contains('beginbfchar') || content.contains('beginbfrange')) {
      return false;
    }
    return content.contains('Tj') ||
        content.contains('TJ') ||
        content.contains('BT');
  }

  static List<_RawPdfStream> _extractStreams(Uint8List bytes, String rawLatin) {
    final results = <_RawPdfStream>[];
    final streamToken = RegExp(r'(?<![A-Za-z0-9_])stream\r?\n?');
    var searchStart = 0;

    while (searchStart < rawLatin.length) {
      final match = streamToken.firstMatch(rawLatin.substring(searchStart));
      if (match == null) break;

      final tokenStart = searchStart + match.start;
      var dataStart = searchStart + match.end;
      // PDF spec: `stream` is followed by either CRLF or LF (avoid consuming
      // raw binary bytes if a malformed marker lacks newline, though standard
      // match above already consumed \r?\n?).
      if (match.group(0) == 'stream' &&
          dataStart < rawLatin.length &&
          rawLatin.codeUnitAt(dataStart) == 0x0D) {
        dataStart++;
        if (dataStart < rawLatin.length &&
            rawLatin.codeUnitAt(dataStart) == 0x0A) {
          dataStart++;
        }
      }

      final endIndex = rawLatin.indexOf('endstream', dataStart);
      if (endIndex < 0) break;

      var dataEnd = endIndex;
      if (dataEnd > dataStart && rawLatin.codeUnitAt(dataEnd - 1) == 0x0A) {
        dataEnd--;
      }
      if (dataEnd > dataStart && rawLatin.codeUnitAt(dataEnd - 1) == 0x0D) {
        dataEnd--;
      }

      final headerStart = tokenStart > 1024 ? tokenStart - 1024 : 0;
      final headerSlice = rawLatin.substring(headerStart, tokenStart);
      final dictStart = headerSlice.lastIndexOf('<<');
      final dictEnd = headerSlice.lastIndexOf('>>');
      final dictionary = (dictStart >= 0 && dictEnd > dictStart)
          ? headerSlice.substring(dictStart, dictEnd + 2)
          : '';

      int? objId;
      final objMatch =
          RegExp(r'(\d+)\s+\d+\s+obj\b').allMatches(headerSlice).lastOrNull;
      if (objMatch != null) {
        objId = int.tryParse(objMatch.group(1)!);
      }

      if (dataEnd >= dataStart && dataEnd <= bytes.length) {
        results.add(
          _RawPdfStream(
            objId: objId,
            dictionary: dictionary,
            rawBytes: bytes.sublist(dataStart, dataEnd),
          ),
        );
      }

      searchStart = endIndex + 'endstream'.length;
    }

    return results;
  }

  static Uint8List? _decodeStreamBytes(_RawPdfStream stream) {
    final dict = stream.dictionary;
    if (dict.isEmpty) {
      return stream.rawBytes;
    }

    var current = stream.rawBytes;
    final hasFlate = dict.contains('/FlateDecode') ||
        RegExp(r'/Filter\s*/Fl\b').hasMatch(dict);
    final hasAsciiHex = dict.contains('/ASCIIHexDecode') ||
        RegExp(r'/Filter\s*/AHx\b').hasMatch(dict);

    if (hasAsciiHex) {
      current = _decodeAsciiHex(latin1.decode(current, allowInvalid: true));
    }

    if (hasFlate) {
      try {
        final decoded = const ZLibDecoder().decodeBytes(current);
        return Uint8List.fromList(decoded);
      } catch (_) {
        try {
          final decoded = Inflate(current).getBytes();
          return Uint8List.fromList(decoded);
        } catch (_) {
          return null;
        }
      }
    }

    // Skip unsupported binary/image filters (DCTDecode, CCITTFaxDecode, etc.)
    if (dict.contains('/Filter') && !hasAsciiHex) {
      return null;
    }
    return current;
  }

  static Uint8List _decodeAsciiHex(String input) {
    final hex = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input.codeUnitAt(i);
      if (ch == 0x3E) break; // '>'
      if (_isHexDigit(ch)) {
        hex.writeCharCode(ch);
      }
    }
    var hexStr = hex.toString();
    if (hexStr.length.isOdd) {
      hexStr = '${hexStr}0';
    }
    final out = <int>[];
    for (var i = 0; i < hexStr.length; i += 2) {
      out.add(int.parse(hexStr.substring(i, i + 2), radix: 16));
    }
    return Uint8List.fromList(out);
  }

  static Map<String, _ToUnicodeCMap> _mapFontNamesToCmaps(
    String rawLatin,
    Map<int, _ToUnicodeCMap> cmapByObjId,
  ) {
    if (cmapByObjId.isEmpty) return const {};

    // Map Font object ID -> ToUnicode object ID
    final fontObjToCmap = <int, _ToUnicodeCMap>{};
    final objRegex = RegExp(
      r'(\d+)\s+\d+\s+obj\b(.*?)endobj',
      dotAll: true,
    );
    for (final match in objRegex.allMatches(rawLatin)) {
      final objId = int.tryParse(match.group(1)!);
      final body = match.group(2)!;
      if (objId == null || !body.contains('/ToUnicode')) continue;
      final tuMatch = RegExp(r'/ToUnicode\s+(\d+)\s+\d+\s+R').firstMatch(body);
      if (tuMatch != null) {
        final cmapId = int.tryParse(tuMatch.group(1)!);
        final cmap = cmapId != null ? cmapByObjId[cmapId] : null;
        if (cmap != null) {
          fontObjToCmap[objId] = cmap;
        }
      }
    }

    if (fontObjToCmap.isEmpty) return const {};

    // Map `/F1 12 0 R` resource entries to font object IDs.
    final result = <String, _ToUnicodeCMap>{};
    final fontRefRegex = RegExp(r'(/[A-Za-z0-9_+.-]+)\s+(\d+)\s+\d+\s+R');
    for (final match in fontRefRegex.allMatches(rawLatin)) {
      final fontName = match.group(1)!;
      final fontObjId = int.tryParse(match.group(2)!);
      final cmap = fontObjId != null ? fontObjToCmap[fontObjId] : null;
      if (cmap != null) {
        result[fontName] = cmap;
      }
    }
    return result;
  }

  static String _parseContentStreamText(
    String content, {
    required Map<String, _ToUnicodeCMap> fontToCmap,
    required _ToUnicodeCMap fallbackCmap,
  }) {
    final out = StringBuffer();
    var inTextObject = false;
    String? activeFontName;
    final operands = <_PdfOperand>[];
    var i = 0;

    void appendPiece(String text) {
      if (text.isEmpty) return;
      out.write(text);
    }

    void ensureWordSpace() {
      if (out.isEmpty) return;
      final s = out.toString();
      final last = s.codeUnitAt(s.length - 1);
      if (last != 0x20 && last != 0x0A && last != 0x09) {
        out.write(' ');
      }
    }

    void ensureNewLine() {
      if (out.isEmpty) return;
      final s = out.toString();
      final last = s.codeUnitAt(s.length - 1);
      if (last != 0x0A) {
        out.write('\n');
      }
    }

    _ToUnicodeCMap? activeCmap() {
      if (activeFontName != null && fontToCmap.containsKey(activeFontName)) {
        return fontToCmap[activeFontName];
      }
      return fallbackCmap.isNotEmpty ? fallbackCmap : null;
    }

    String decodeOperand(_PdfOperand op) {
      final cmap = activeCmap();
      if (op.isHex) {
        if (cmap != null && cmap.isNotEmpty) {
          final mapped = cmap.decodeHex(op.raw);
          if (mapped != null) return mapped;
        }
        return _decodeBytesAsText(_decodeAsciiHex(op.raw));
      } else {
        final rawBytes = op.bytes;
        if (cmap != null && cmap.isNotEmpty && cmap.hasSingleByteMappings) {
          final mapped = cmap.decodeBytes(rawBytes);
          if (mapped != null) return mapped;
        }
        return _decodeBytesAsText(rawBytes);
      }
    }

    while (i < content.length) {
      final ch = content.codeUnitAt(i);

      // Skip whitespace
      if (_isWhitespace(ch)) {
        i++;
        continue;
      }

      // Skip comments
      if (ch == 0x25) {
        while (i < content.length &&
            content.codeUnitAt(i) != 0x0A &&
            content.codeUnitAt(i) != 0x0D) {
          i++;
        }
        continue;
      }

      // Literal string (...)
      if (ch == 0x28) {
        final parsed = _readLiteralString(content, i);
        i = parsed.nextIndex;
        operands.add(_PdfOperand.literal(parsed.bytes));
        continue;
      }

      // Dict << ... >> vs Hex string <...>
      if (ch == 0x3C) {
        if (i + 1 < content.length && content.codeUnitAt(i + 1) == 0x3C) {
          i += 2;
          continue;
        }
        final end = content.indexOf('>', i + 1);
        if (end < 0) break;
        final hexBody = content.substring(i + 1, end);
        operands.add(_PdfOperand.hex(hexBody));
        i = end + 1;
        continue;
      }

      if (ch == 0x3E) {
        i++;
        continue;
      }

      // Array [ ... ] for TJ
      if (ch == 0x5B) {
        final arrayOperands = <_PdfOperand>[];
        i++;
        while (i < content.length) {
          final ach = content.codeUnitAt(i);
          if (_isWhitespace(ach)) {
            i++;
            continue;
          }
          if (ach == 0x5D) {
            i++;
            break;
          }
          if (ach == 0x28) {
            final parsed = _readLiteralString(content, i);
            i = parsed.nextIndex;
            arrayOperands.add(_PdfOperand.literal(parsed.bytes));
            continue;
          }
          if (ach == 0x3C) {
            final end = content.indexOf('>', i + 1);
            if (end < 0) {
              i = content.length;
              break;
            }
            arrayOperands.add(_PdfOperand.hex(content.substring(i + 1, end)));
            i = end + 1;
            continue;
          }
          // Number inside TJ array
          final start = i;
          while (i < content.length &&
              !_isWhitespace(content.codeUnitAt(i)) &&
              content.codeUnitAt(i) != 0x5D &&
              content.codeUnitAt(i) != 0x28 &&
              content.codeUnitAt(i) != 0x3C) {
            i++;
          }
          final numVal = double.tryParse(content.substring(start, i));
          if (numVal != null) {
            arrayOperands.add(_PdfOperand.number(numVal));
          }
        }
        operands.add(_PdfOperand.array(arrayOperands));
        continue;
      }

      // Read name or operator/number token
      final start = i;
      if (ch == 0x2F) {
        i++;
      }
      while (i < content.length && !_isDelimiterOrWhitespace(content.codeUnitAt(i))) {
        i++;
      }
      if (i == start) {
        i++;
        continue;
      }
      final token = content.substring(start, i);

      if (token.startsWith('/')) {
        operands.add(_PdfOperand.name(token));
        continue;
      }

      final numVal = double.tryParse(token);
      if (numVal != null) {
        operands.add(_PdfOperand.number(numVal));
        continue;
      }

      // Handle PDF operators
      switch (token) {
        case 'BT':
          inTextObject = true;
          break;
        case 'ET':
          if (inTextObject) {
            ensureNewLine();
          }
          inTextObject = false;
          break;
        case 'Tf':
          if (operands.length >= 2 && operands[operands.length - 2].isName) {
            activeFontName = operands[operands.length - 2].raw;
          }
          break;
        case 'Td':
        case 'TD':
          if (inTextObject && operands.length >= 2) {
            final dx = operands[operands.length - 2].numberValue ?? 0;
            final dy = operands[operands.length - 1].numberValue ?? 0;
            if (dy.abs() > 2) {
              ensureNewLine();
            } else if (dx.abs() > 2) {
              ensureWordSpace();
            }
          }
          break;
        case 'T*':
          if (inTextObject) {
            ensureNewLine();
          }
          break;
        case 'Tm':
          if (inTextObject && operands.length >= 6) {
            ensureNewLine();
          }
          break;
        case 'Tj':
          if (inTextObject && operands.isNotEmpty) {
            appendPiece(decodeOperand(operands.last));
          }
          break;
        case '\'':
          if (inTextObject && operands.isNotEmpty) {
            ensureNewLine();
            appendPiece(decodeOperand(operands.last));
          }
          break;
        case '"':
          if (inTextObject && operands.isNotEmpty) {
            ensureNewLine();
            appendPiece(decodeOperand(operands.last));
          }
          break;
        case 'TJ':
          if (inTextObject &&
              operands.isNotEmpty &&
              operands.last.arrayItems != null) {
            for (final item in operands.last.arrayItems!) {
              if (item.isNumber) {
                if ((item.numberValue ?? 0) <= -140) {
                  ensureWordSpace();
                }
              } else {
                appendPiece(decodeOperand(item));
              }
            }
          }
          break;
      }

      operands.clear();
    }

    return out.toString();
  }

  static _LiteralStringResult _readLiteralString(String content, int openParenIndex) {
    final bytes = <int>[];
    var i = openParenIndex + 1;
    var depth = 1;

    while (i < content.length && depth > 0) {
      final ch = content.codeUnitAt(i);
      if (ch == 0x5C) {
        // Backslash escape
        i++;
        if (i >= content.length) break;
        final esc = content.codeUnitAt(i);
        switch (esc) {
          case 0x6E: // n
            bytes.add(0x0A);
            i++;
            break;
          case 0x72: // r
            bytes.add(0x0D);
            i++;
            break;
          case 0x74: // t
            bytes.add(0x09);
            i++;
            break;
          case 0x62: // b
            bytes.add(0x08);
            i++;
            break;
          case 0x66: // f
            bytes.add(0x0C);
            i++;
            break;
          case 0x0D: // CR line continuation
            i++;
            if (i < content.length && content.codeUnitAt(i) == 0x0A) {
              i++;
            }
            break;
          case 0x0A: // LF line continuation
            i++;
            break;
          default:
            if (esc >= 0x30 && esc <= 0x37) {
              var oct = esc - 0x30;
              i++;
              for (var k = 0; k < 2 && i < content.length; k++) {
                final next = content.codeUnitAt(i);
                if (next >= 0x30 && next <= 0x37) {
                  oct = (oct * 8) + (next - 0x30);
                  i++;
                } else {
                  break;
                }
              }
              bytes.add(oct & 0xFF);
            } else {
              bytes.add(esc);
              i++;
            }
        }
        continue;
      }

      if (ch == 0x28) {
        depth++;
        bytes.add(ch);
        i++;
        continue;
      }

      if (ch == 0x29) {
        depth--;
        if (depth == 0) {
          i++;
          break;
        }
        bytes.add(ch);
        i++;
        continue;
      }

      bytes.add(ch);
      i++;
    }

    return _LiteralStringResult(Uint8List.fromList(bytes), i);
  }

  static String _decodeBytesAsText(Uint8List bytes) {
    if (bytes.isEmpty) return '';
    // UTF-16BE BOM
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      final units = <int>[];
      for (var i = 2; i + 1 < bytes.length; i += 2) {
        units.add((bytes[i] << 8) | bytes[i + 1]);
      }
      return String.fromCharCodes(units);
    }

    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.writeCharCode(_winAnsiTable[b] ?? b);
    }
    return buffer.toString();
  }

  static String _normalizeExtractedText(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    final cleanedLines = <String>[];
    for (final line in lines) {
      final collapsed = line.replaceAll(RegExp(r'[ \t\x00-\x08\x0B\x0C\x0E-\x1F]+'), ' ').trim();
      if (collapsed.isNotEmpty) {
        cleanedLines.add(collapsed);
      }
    }
    return cleanedLines.join('\n');
  }

  static bool _isWhitespace(int ch) =>
      ch == 0x20 || ch == 0x09 || ch == 0x0A || ch == 0x0D || ch == 0x0C || ch == 0x00;

  static bool _isDelimiterOrWhitespace(int ch) =>
      _isWhitespace(ch) ||
      ch == 0x28 ||
      ch == 0x29 ||
      ch == 0x3C ||
      ch == 0x3E ||
      ch == 0x5B ||
      ch == 0x5D ||
      ch == 0x7B ||
      ch == 0x7D ||
      ch == 0x2F ||
      ch == 0x25;

  static bool _isHexDigit(int ch) =>
      (ch >= 0x30 && ch <= 0x39) ||
      (ch >= 0x41 && ch <= 0x46) ||
      (ch >= 0x61 && ch <= 0x66);

  // Windows-1252 / WinAnsiEncoding extensions for 0x80..0x9F.
  static const Map<int, int> _winAnsiTable = {
    0x80: 0x20AC,
    0x82: 0x201A,
    0x83: 0x0192,
    0x84: 0x201E,
    0x85: 0x2026,
    0x86: 0x2020,
    0x87: 0x2021,
    0x88: 0x02C6,
    0x89: 0x2030,
    0x8A: 0x0160,
    0x8B: 0x2039,
    0x8C: 0x0152,
    0x8E: 0x017D,
    0x91: 0x2018,
    0x92: 0x2019,
    0x93: 0x201C,
    0x94: 0x201D,
    0x95: 0x2022,
    0x96: 0x2013,
    0x97: 0x2014,
    0x98: 0x02DC,
    0x99: 0x2122,
    0x9A: 0x0161,
    0x9B: 0x203A,
    0x9C: 0x0153,
    0x9E: 0x017E,
    0x9F: 0x0178,
  };
}

class _RawPdfStream {
  final int? objId;
  final String dictionary;
  final Uint8List rawBytes;

  const _RawPdfStream({
    required this.objId,
    required this.dictionary,
    required this.rawBytes,
  });
}

class _LiteralStringResult {
  final Uint8List bytes;
  final int nextIndex;

  const _LiteralStringResult(this.bytes, this.nextIndex);
}

class _PdfOperand {
  final String raw;
  final Uint8List bytes;
  final double? numberValue;
  final List<_PdfOperand>? arrayItems;
  final bool isHex;
  final bool isName;
  final bool isNumber;

  const _PdfOperand._({
    this.raw = '',
    required this.bytes,
    this.numberValue,
    this.arrayItems,
    this.isHex = false,
    this.isName = false,
    this.isNumber = false,
  });

  factory _PdfOperand.literal(Uint8List bytes) => _PdfOperand._(bytes: bytes);

  factory _PdfOperand.hex(String rawHex) =>
      _PdfOperand._(raw: rawHex, bytes: Uint8List(0), isHex: true);

  factory _PdfOperand.name(String name) =>
      _PdfOperand._(raw: name, bytes: Uint8List(0), isName: true);

  factory _PdfOperand.number(double value) =>
      _PdfOperand._(bytes: Uint8List(0), numberValue: value, isNumber: true);

  factory _PdfOperand.array(List<_PdfOperand> items) =>
      _PdfOperand._(bytes: Uint8List(0), arrayItems: items);
}

class _ToUnicodeCMap {
  final Map<int, String> _oneByte = {};
  final Map<int, String> _twoByte = {};

  bool get isNotEmpty => _oneByte.isNotEmpty || _twoByte.isNotEmpty;
  bool get hasSingleByteMappings => _oneByte.isNotEmpty;

  void merge(_ToUnicodeCMap other) {
    _oneByte.addAll(other._oneByte);
    _twoByte.addAll(other._twoByte);
  }

  static _ToUnicodeCMap parse(String cmapText) {
    final cmap = _ToUnicodeCMap();

    final bfCharBlocks = RegExp(
      r'beginbfchar(.*?)endbfchar',
      dotAll: true,
    ).allMatches(cmapText);
    for (final block in bfCharBlocks) {
      final pairs = RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>')
          .allMatches(block.group(1)!);
      for (final p in pairs) {
        final srcHex = p.group(1)!;
        final dstText = _decodeUtf16BeHex(p.group(2)!);
        final code = int.tryParse(srcHex, radix: 16);
        if (code == null || dstText.isEmpty) continue;
        if (srcHex.length <= 2) {
          cmap._oneByte[code] = dstText;
        } else {
          cmap._twoByte[code] = dstText;
        }
      }
    }

    final bfRangeBlocks = RegExp(
      r'beginbfrange(.*?)endbfrange',
      dotAll: true,
    ).allMatches(cmapText);
    for (final block in bfRangeBlocks) {
      final body = block.group(1)!;
      // Format 1: <start> <end> <dstStart>
      final simpleRanges = RegExp(
        r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>',
      ).allMatches(body);
      for (final r in simpleRanges) {
        final startHex = r.group(1)!;
        final endHex = r.group(2)!;
        final startCode = int.tryParse(startHex, radix: 16);
        final endCode = int.tryParse(endHex, radix: 16);
        final dstBase = int.tryParse(r.group(3)!, radix: 16);
        if (startCode == null || endCode == null || dstBase == null) continue;
        if (endCode - startCode > 512) continue;

        final targetMap = startHex.length <= 2 ? cmap._oneByte : cmap._twoByte;
        for (var c = startCode; c <= endCode; c++) {
          targetMap[c] = String.fromCharCode(dstBase + (c - startCode));
        }
      }

      // Format 2: <start> <end> [<d1> <d2> ...]
      final arrayRanges = RegExp(
        r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*\[(.*?)\]',
        dotAll: true,
      ).allMatches(body);
      for (final r in arrayRanges) {
        final startHex = r.group(1)!;
        final startCode = int.tryParse(startHex, radix: 16);
        final endCode = int.tryParse(r.group(2)!, radix: 16);
        if (startCode == null || endCode == null) continue;
        final dstItems = RegExp(r'<([0-9A-Fa-f]+)>')
            .allMatches(r.group(3)!)
            .map((m) => _decodeUtf16BeHex(m.group(1)!))
            .toList();
        final targetMap = startHex.length <= 2 ? cmap._oneByte : cmap._twoByte;
        for (var idx = 0; idx < dstItems.length; idx++) {
          final code = startCode + idx;
          if (code > endCode) break;
          if (dstItems[idx].isNotEmpty) {
            targetMap[code] = dstItems[idx];
          }
        }
      }
    }

    return cmap;
  }

  String? decodeHex(String rawHex) {
    final cleaned = rawHex.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return '';

    final useTwoByte = _twoByte.isNotEmpty && cleaned.length >= 4 && cleaned.length % 4 == 0;
    final out = StringBuffer();
    var hits = 0;

    if (useTwoByte) {
      for (var i = 0; i + 3 < cleaned.length; i += 4) {
        final code = int.tryParse(cleaned.substring(i, i + 4), radix: 16);
        if (code == null) continue;
        final mapped = _twoByte[code];
        if (mapped != null) {
          out.write(mapped);
          hits++;
        } else if (code >= 0x20 && code <= 0x7E) {
          out.writeCharCode(code);
        }
      }
      return hits > 0 ? out.toString() : null;
    }

    if (_oneByte.isNotEmpty) {
      for (var i = 0; i + 1 < cleaned.length; i += 2) {
        final code = int.tryParse(cleaned.substring(i, i + 2), radix: 16);
        if (code == null) continue;
        final mapped = _oneByte[code];
        if (mapped != null) {
          out.write(mapped);
          hits++;
        } else if (code >= 0x20 && code <= 0xFF) {
          out.writeCharCode(PdfTextExtractor._winAnsiTable[code] ?? code);
        }
      }
      return hits > 0 ? out.toString() : null;
    }
    return null;
  }

  String? decodeBytes(Uint8List bytes) {
    if (_oneByte.isEmpty) return null;
    final out = StringBuffer();
    var hits = 0;
    for (final b in bytes) {
      final mapped = _oneByte[b];
      if (mapped != null) {
        out.write(mapped);
        hits++;
      } else {
        out.writeCharCode(PdfTextExtractor._winAnsiTable[b] ?? b);
      }
    }
    return hits > 0 ? out.toString() : null;
  }

  static String _decodeUtf16BeHex(String hex) {
    var clean = hex.trim();
    if (clean.length <= 2) {
      final val = int.tryParse(clean, radix: 16);
      return val != null ? String.fromCharCode(val) : '';
    }
    while (clean.length % 4 != 0) {
      clean = '0$clean';
    }
    final units = <int>[];
    for (var i = 0; i < clean.length; i += 4) {
      final u = int.tryParse(clean.substring(i, i + 4), radix: 16);
      if (u != null && u != 0) {
        units.add(u);
      }
    }
    return String.fromCharCodes(units);
  }
}
