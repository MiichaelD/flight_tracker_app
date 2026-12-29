import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Decodes user-selected files from Google Drive or device storage into text
/// ready for [FlightNotesImporter].
///
/// Supports:
/// - `.docx` (including Google Docs exported by Android/iOS Google Drive pickers)
/// - `.txt`, `.md`, `.csv`
/// - `.json` (`flighty_backup_v1.json` and Google Keep Takeout `.json` notes)
abstract final class FlightFileDecoder {
  /// Decodes raw [bytes] from [fileName] into plain text or JSON string.
  ///
  /// Throws a [FormatException] with a user-friendly message for unsupported
  /// binary formats (such as PDF or images).
  static String decode(
    Uint8List bytes, {
    required String fileName,
  }) {
    if (bytes.isEmpty) {
      throw const FormatException('The selected file is empty.');
    }

    final lowerName = fileName.toLowerCase();

    // Detect PDF binary header (%PDF-)
    if (lowerName.endsWith('.pdf') ||
        (bytes.length >= 4 &&
            bytes[0] == 0x25 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x44 &&
            bytes[3] == 0x46)) {
      throw const FormatException(
        'PDF files are not supported directly. Export or download as Plain Text (.txt), Word (.docx), or JSON (.json).',
      );
    }

    // Detect DOCX / OOXML ZIP archive (PK\x03\x04 magic bytes or .docx extension)
    final isZipMagic = bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;

    if (lowerName.endsWith('.docx') || isZipMagic) {
      return _decodeDocx(bytes);
    }

    // Plain text / Markdown / JSON (including UTF-8 BOM stripping)
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return text;
  }

  static String _decodeDocx(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException(
        'Could not read DOCX archive. Try exporting the document as Plain Text (.txt) or .docx.',
      );
    }

    final docFile = archive.findFile('word/document.xml');
    if (docFile == null) {
      throw const FormatException(
        'This ZIP file does not contain a Word/Google Docs document (missing word/document.xml).',
      );
    }

    final xmlContent = utf8.decode(docFile.content as List<int>);
    final document = XmlDocument.parse(xmlContent);
    final lines = <String>[];

    for (final paragraph in document.findAllElements('p', namespaceUri: '*')) {
      final buf = StringBuffer();
      for (final node in paragraph.descendants) {
        if (node is XmlElement) {
          if (node.name.local == 't') {
            buf.write(node.innerText);
          } else if (node.name.local == 'tab') {
            buf.write(' ');
          } else if (node.name.local == 'br') {
            buf.write('\n');
          }
        }
      }
      final line = buf.toString().trim();
      if (line.isNotEmpty) {
        lines.add(line);
      }
    }

    return lines.join('\n');
  }
}
