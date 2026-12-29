/// Supported Google note/document feed sources.
enum GoogleFeedKind {
  googleDocs('Google Docs'),
  googleKeep('Google Keep');

  const GoogleFeedKind(this.label);
  final String label;
}

/// Parsed reference to a user-supplied Google Docs or Google Keep URL.
class ParsedGoogleFeedRef {
  const ParsedGoogleFeedRef({
    required this.kind,
    required this.resourceId,
    required this.originalUrl,
    this.tabId,
  });

  final GoogleFeedKind kind;

  /// Google Doc ID (`/document/d/<id>`) or Google Keep Note ID (`#NOTE/<id>`).
  final String resourceId;

  /// Optional Google Docs tab ID (`?tab=t.0`).
  final String? tabId;

  /// Raw URL provided by the user.
  final String originalUrl;

  /// Direct keyless plain-text export URL (works when the doc is shared as
  /// "Anyone with the link can view").
  Uri? get publicExportUri {
    if (kind != GoogleFeedKind.googleDocs) return null;
    return Uri.https(
      'docs.google.com',
      '/document/d/$resourceId/export',
      <String, String>{
        'format': 'txt',
        if (tabId != null && tabId!.isNotEmpty) 'tab': tabId!,
      },
    );
  }

  /// Official Google Docs REST API v1 URI (requires OAuth Bearer token with
  /// `documents.readonly` or `drive.readonly` scope).
  Uri? get docsApiUri {
    if (kind != GoogleFeedKind.googleDocs) return null;
    return Uri.https(
      'docs.googleapis.com',
      '/v1/documents/$resourceId',
      const <String, String>{'includeTabsContent': 'true'},
    );
  }

  /// Official Google Keep REST API v1 URI (Workspace Enterprise only).
  Uri? get keepApiUri {
    if (kind != GoogleFeedKind.googleKeep) return null;
    return Uri.https('keep.googleapis.com', '/v1/notes/$resourceId');
  }
}

/// Pure-Dart URL and REST JSON payload parsers for Google Docs & Google Keep.
abstract final class GoogleFeedParser {
  static final RegExp _docsUrlPattern = RegExp(
    r'docs\.google\.com/document/(?:u/\d+/)?d/([A-Za-z0-9_-]{10,})',
    caseSensitive: false,
  );

  static final RegExp _keepFragmentPattern = RegExp(
    r'(?:NOTE|LIST)/([A-Za-z0-9_.-]{6,})',
    caseSensitive: false,
  );

  /// Parses a Google Docs or Google Keep URL into a [ParsedGoogleFeedRef],
  /// returning `null` if [rawInput] does not match either format.
  static ParsedGoogleFeedRef? parseUrl(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final docsMatch = _docsUrlPattern.firstMatch(trimmed);
    if (docsMatch != null) {
      final docId = docsMatch.group(1)!;
      final uri = Uri.tryParse(trimmed);
      final tabId = uri?.queryParameters['tab'];
      return ParsedGoogleFeedRef(
        kind: GoogleFeedKind.googleDocs,
        resourceId: docId,
        tabId: (tabId != null && tabId.trim().isNotEmpty) ? tabId.trim() : null,
        originalUrl: trimmed,
      );
    }

    if (trimmed.toLowerCase().contains('keep.google.com')) {
      final keepMatch = _keepFragmentPattern.firstMatch(trimmed);
      if (keepMatch != null) {
        return ParsedGoogleFeedRef(
          kind: GoogleFeedKind.googleKeep,
          resourceId: keepMatch.group(1)!,
          originalUrl: trimmed,
        );
      }
    }

    return null;
  }

  /// Extracts plain text from a Google Docs API v1 JSON response
  /// (`GET /v1/documents/{id}?includeTabsContent=true`), supporting both
  /// multi-tab documents (`tabs[]`) and legacy single-body (`body`) payloads.
  static String extractPlainTextFromDocsApiJson(
    Map<String, dynamic> docJson, {
    String? tabId,
  }) {
    final tabs = docJson['tabs'];
    if (tabs is List<dynamic> && tabs.isNotEmpty) {
      final targetTab = _findTab(tabs, tabId) ?? tabs.first;
      if (targetTab is Map<String, dynamic>) {
        final documentTab = targetTab['documentTab'];
        if (documentTab is Map<String, dynamic>) {
          final body = documentTab['body'];
          if (body is Map<String, dynamic>) {
            return _extractBodyText(body);
          }
        }
      }
    }

    final body = docJson['body'];
    if (body is Map<String, dynamic>) {
      return _extractBodyText(body);
    }
    return '';
  }

  static Map<String, dynamic>? _findTab(
    List<dynamic> tabs,
    String? targetTabId,
  ) {
    if (targetTabId == null || targetTabId.isEmpty) return null;
    for (final rawTab in tabs) {
      if (rawTab is! Map<String, dynamic>) continue;
      final props = rawTab['tabProperties'];
      if (props is Map<String, dynamic> && props['tabId'] == targetTabId) {
        return rawTab;
      }
      final children = rawTab['childTabs'];
      if (children is List<dynamic>) {
        final found = _findTab(children, targetTabId);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String _extractBodyText(Map<String, dynamic> body) {
    final buffer = StringBuffer();
    final content = body['content'];
    if (content is! List<dynamic>) return '';

    for (final element in content) {
      if (element is! Map<String, dynamic>) continue;

      final paragraph = element['paragraph'];
      if (paragraph is Map<String, dynamic>) {
        final elements = paragraph['elements'];
        if (elements is List<dynamic>) {
          for (final pEl in elements) {
            if (pEl is! Map<String, dynamic>) continue;
            final textRun = pEl['textRun'];
            if (textRun is Map<String, dynamic>) {
              final text = textRun['content'];
              if (text is String) buffer.write(text);
            }
          }
        }
      }

      final table = element['table'];
      if (table is Map<String, dynamic>) {
        final rows = table['tableRows'];
        if (rows is List<dynamic>) {
          for (final row in rows) {
            if (row is! Map<String, dynamic>) continue;
            final cells = row['tableCells'];
            if (cells is List<dynamic>) {
              for (final cell in cells) {
                if (cell is Map<String, dynamic>) {
                  buffer.write(_extractBodyText(cell));
                }
              }
            }
          }
        }
      }
    }

    return buffer.toString();
  }

  /// Extracts plain text from either:
  /// 1. Official Google Keep API v1 JSON (`body.text.text` / `body.list.listItems`), OR
  /// 2. Google Takeout Keep `.json` export (`textContent` / `listContent`).
  static String extractPlainTextFromKeepJson(Map<String, dynamic> json) {
    // Google Takeout Keep JSON format
    final textContent = json['textContent'];
    if (textContent is String && textContent.trim().isNotEmpty) {
      return textContent;
    }
    final listContent = json['listContent'];
    if (listContent is List<dynamic>) {
      final lines = <String>[];
      for (final item in listContent) {
        if (item is Map<String, dynamic> && item['text'] is String) {
          lines.add(item['text'] as String);
        }
      }
      if (lines.isNotEmpty) return lines.join('\n');
    }

    // Official Google Keep API v1 format
    final body = json['body'];
    if (body is Map<String, dynamic>) {
      final textSection = body['text'];
      if (textSection is Map<String, dynamic> && textSection['text'] is String) {
        return textSection['text'] as String;
      }
      final listSection = body['list'];
      if (listSection is Map<String, dynamic>) {
        final items = listSection['listItems'];
        if (items is List<dynamic>) {
          final lines = <String>[];
          for (final item in items) {
            if (item is! Map<String, dynamic>) continue;
            final itemText = item['text'];
            if (itemText is Map<String, dynamic> && itemText['text'] is String) {
              lines.add(itemText['text'] as String);
            }
          }
          return lines.join('\n');
        }
      }
    }
    return '';
  }
}
