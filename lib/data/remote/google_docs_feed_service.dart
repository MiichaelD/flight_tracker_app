import 'dart:convert';

import 'package:http/http.dart' as http;

import 'google_feed_parser.dart';

/// Structured error categories returned when fetching a remote Google Doc or Keep feed.
enum GoogleFeedErrorCode {
  invalidUrl,
  authRequired,
  keepConsumerApiRestricted,
  notFound,
  networkOrCors,
  apiError,
}

class GoogleFeedException implements Exception {
  const GoogleFeedException(this.code, this.message);

  final GoogleFeedErrorCode code;
  final String message;

  @override
  String toString() => 'GoogleFeedException(${code.name}): $message';
}

/// Fetched plain-text payload from a Google Docs or Google Keep source.
class GoogleFeedFetchResult {
  const GoogleFeedFetchResult({
    required this.ref,
    required this.plainText,
    required this.usedAuthentication,
    this.documentTitle,
  });

  final ParsedGoogleFeedRef ref;
  final String plainText;
  final bool usedAuthentication;
  final String? documentTitle;
}

/// Fetches flight notes from user-provided Google Docs (or Enterprise Google
/// Keep) URLs without storing any hardcoded documents or user credentials.
class GoogleDocsFeedService {
  GoogleDocsFeedService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<GoogleFeedFetchResult> fetchFromUrl(
    String rawUrl, {
    String? bearerToken,
  }) async {
    final ref = GoogleFeedParser.parseUrl(rawUrl);
    if (ref == null) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.invalidUrl,
        'Paste a valid Google Docs URL (docs.google.com/document/d/...) or Google Keep note URL (keep.google.com/#NOTE/...).',
      );
    }
    return fetch(ref, bearerToken: bearerToken);
  }

  Future<GoogleFeedFetchResult> fetch(
    ParsedGoogleFeedRef ref, {
    String? bearerToken,
  }) async {
    final cleanToken = bearerToken?.trim();
    final hasToken = cleanToken != null && cleanToken.isNotEmpty;

    if (ref.kind == GoogleFeedKind.googleKeep) {
      return _fetchKeep(ref, bearerToken: hasToken ? cleanToken : null);
    }
    return _fetchDocs(ref, bearerToken: hasToken ? cleanToken : null);
  }

  Future<GoogleFeedFetchResult> _fetchDocs(
    ParsedGoogleFeedRef ref, {
    String? bearerToken,
  }) async {
    // 1. Authenticated path: Official Google Docs REST API v1 (supports private
    //    docs, multi-tab docs via includeTabsContent=true, and full Web CORS).
    if (bearerToken != null) {
      final uri = ref.docsApiUri!;
      final http.Response resp;
      try {
        resp = await _client.get(
          uri,
          headers: <String, String>{
            'Authorization': 'Bearer $bearerToken',
            'Accept': 'application/json',
          },
        );
      } catch (e) {
        throw GoogleFeedException(
          GoogleFeedErrorCode.networkOrCors,
          'Could not reach docs.googleapis.com ($e). Check your connection.',
        );
      }

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        throw const GoogleFeedException(
          GoogleFeedErrorCode.authRequired,
          'Access denied by Google Docs API (401/403). Sign in with Google again or ensure the OAuth token includes the documents.readonly scope.',
        );
      }
      if (resp.statusCode == 404) {
        throw const GoogleFeedException(
          GoogleFeedErrorCode.notFound,
          'Google Doc not found (404). Check the URL and confirm your signed-in account has access.',
        );
      }
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw GoogleFeedException(
          GoogleFeedErrorCode.apiError,
          'Google Docs API returned HTTP ${resp.statusCode}.',
        );
      }

      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final text = GoogleFeedParser.extractPlainTextFromDocsApiJson(
        decoded,
        tabId: ref.tabId,
      );
      return GoogleFeedFetchResult(
        ref: ref,
        plainText: text,
        usedAuthentication: true,
        documentTitle: decoded['title'] as String?,
      );
    }

    // 2. Unauthenticated path: Direct plain-text export for link-shared docs
    //    ("Anyone with the link -> Viewer").
    final exportUri = ref.publicExportUri!;
    final http.Response resp;
    try {
      resp = await _client.get(exportUri);
    } catch (_) {
      // On Flutter Web, a 302 redirect to accounts.google.com/ServiceLogin fails
      // CORS in the browser and surfaces as an http.ClientException.
      throw const GoogleFeedException(
        GoogleFeedErrorCode.authRequired,
        'This Google Doc appears private (login required). Either sign in with Google / provide an OAuth token below, or set the doc sharing to "Anyone with the link → Viewer" for keyless loading.',
      );
    }

    final contentType = (resp.headers['content-type'] ?? '').toLowerCase();
    final bodyLower = resp.body.trimLeft().toLowerCase();
    final looksLikeLoginHtml = contentType.contains('text/html') ||
        bodyLower.startsWith('<!doctype html') ||
        bodyLower.startsWith('<html');

    if (resp.statusCode == 401 ||
        resp.statusCode == 403 ||
        resp.statusCode == 302 ||
        looksLikeLoginHtml) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.authRequired,
        'This Google Doc is private and requires a Google account login. Either sign in with Google / paste an OAuth token below, or change sharing to "Anyone with the link → Viewer".',
      );
    }
    if (resp.statusCode == 404) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.notFound,
        'Google Doc not found (404). Verify the document link.',
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw GoogleFeedException(
        GoogleFeedErrorCode.apiError,
        'Could not export Google Doc (HTTP ${resp.statusCode}).',
      );
    }

    return GoogleFeedFetchResult(
      ref: ref,
      plainText: resp.body,
      usedAuthentication: false,
    );
  }

  Future<GoogleFeedFetchResult> _fetchKeep(
    ParsedGoogleFeedRef ref, {
    String? bearerToken,
  }) async {
    if (bearerToken == null) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.keepConsumerApiRestricted,
        'Google Keep notes cannot be fetched publicly without Enterprise Workspace API access. Fastest flow: in Google Keep tap "⋮ → Copy to Google Docs" and paste that Google Docs link here, or paste the note text / Google Takeout Keep JSON in the Paste tab.',
      );
    }

    final uri = ref.keepApiUri!;
    final http.Response resp;
    try {
      resp = await _client.get(
        uri,
        headers: <String, String>{
          'Authorization': 'Bearer $bearerToken',
          'Accept': 'application/json',
        },
      );
    } catch (e) {
      throw GoogleFeedException(
        GoogleFeedErrorCode.networkOrCors,
        'Could not reach keep.googleapis.com ($e).',
      );
    }

    if (resp.statusCode == 401 || resp.statusCode == 403) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.keepConsumerApiRestricted,
        'Google Keep API denied access (401/403). Google restricts keep.googleapis.com to Workspace Enterprise domain-wide delegation. Use Keep\'s "⋮ → Copy to Google Docs" and link the Google Doc instead.',
      );
    }
    if (resp.statusCode == 404) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.notFound,
        'Google Keep note not found (404).',
      );
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw GoogleFeedException(
        GoogleFeedErrorCode.apiError,
        'Google Keep API returned HTTP ${resp.statusCode}.',
      );
    }

    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final text = GoogleFeedParser.extractPlainTextFromKeepJson(decoded);
    return GoogleFeedFetchResult(
      ref: ref,
      plainText: text,
      usedAuthentication: true,
      documentTitle: decoded['title'] as String?,
    );
  }
}
