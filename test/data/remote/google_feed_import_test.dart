import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flight_tracker/core/utils/flight_file_decoder.dart';
import 'package:flight_tracker/core/utils/flight_notes_importer.dart';
import 'package:flight_tracker/data/remote/google_docs_feed_service.dart';
import 'package:flight_tracker/data/remote/google_feed_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('GoogleFeedParser', () {
    test('parses Google Docs URL with tab query param cleanly', () {
      final ref = GoogleFeedParser.parseUrl(
        'https://docs.google.com/document/d/AbCdEfGhIjKlMnOpQrStUvWxYz123456/edit?tab=t.0',
      );
      expect(ref, isNotNull);
      expect(ref!.kind, GoogleFeedKind.googleDocs);
      expect(ref.resourceId, 'AbCdEfGhIjKlMnOpQrStUvWxYz123456');
      expect(ref.tabId, 't.0');
      expect(
        ref.publicExportUri.toString(),
        'https://docs.google.com/document/d/AbCdEfGhIjKlMnOpQrStUvWxYz123456/export?format=txt&tab=t.0',
      );
    });

    test('parses Google Keep URL note ID cleanly', () {
      final ref = GoogleFeedParser.parseUrl(
        'https://keep.google.com/#NOTE/1ExampleKeepNoteId_abc123XYZ',
      );
      expect(ref, isNotNull);
      expect(ref!.kind, GoogleFeedKind.googleKeep);
      expect(ref.resourceId, '1ExampleKeepNoteId_abc123XYZ');
      expect(ref.publicExportUri, isNull);
    });

    test('extracts plain text from multi-tab Google Docs API v1 JSON', () {
      final docJson = <String, dynamic>{
        'title': 'Flights Log',
        'tabs': <dynamic>[
          <String, dynamic>{
            'tabProperties': <String, dynamic>{'tabId': 't.0'},
            'documentTab': <String, dynamic>{
              'body': <String, dynamic>{
                'content': <dynamic>[
                  <String, dynamic>{
                    'paragraph': <String, dynamic>{
                      'elements': <dynamic>[
                        <String, dynamic>{
                          'textRun': <String, dynamic>{
                            'content': 'SFO - LHR 2026 Nov\n',
                          },
                        },
                      ],
                    },
                  },
                ],
              },
            },
          },
          <String, dynamic>{
            'tabProperties': <String, dynamic>{'tabId': 't.1'},
            'documentTab': <String, dynamic>{
              'body': <String, dynamic>{
                'content': <dynamic>[
                  <String, dynamic>{
                    'paragraph': <String, dynamic>{
                      'elements': <dynamic>[
                        <String, dynamic>{
                          'textRun': <String, dynamic>{
                            'content': 'SFO - NRT 2025 Dec\n',
                          },
                        },
                      ],
                    },
                  },
                ],
              },
            },
          },
        ],
      };

      expect(
        GoogleFeedParser.extractPlainTextFromDocsApiJson(docJson, tabId: 't.1')
            .trim(),
        'SFO - NRT 2025 Dec',
      );
    });

    test('extracts Google Keep Takeout JSON directly inside FlightNotesImporter', () {
      const takeoutJson = '''
{
  "title": "Flights",
  "textContent": "SFO - LHR 2025 Sep\\nLHR - SFO 2025 Sep"
}
''';
      const importer = FlightNotesImporter();
      final result = importer.parse(
        takeoutJson,
        nowUtc: DateTime.utc(2026, 12, 23),
      );
      expect(result.flights, hasLength(2));
      expect(result.flights.first.origin.iataCode, 'SFO');
      expect(result.flights.first.destination.iataCode, 'LHR');
    });
  });

  group('GoogleDocsFeedService', () {
    test('fetches public link-shared Google Doc without auth', () async {
      final mockClient = MockClient((http.Request req) async {
        expect(req.url.host, 'docs.google.com');
        expect(req.url.queryParameters['format'], 'txt');
        return http.Response(
          'SFO - LHR 2026 Nov\nLHR - SFO 2026 Nov\n',
          200,
          headers: const <String, String>{'content-type': 'text/plain'},
        );
      });

      final service = GoogleDocsFeedService(client: mockClient);
      final fetched = await service.fetchFromUrl(
        'https://docs.google.com/document/d/AbCdEfGhIjKlMnOpQrStUvWxYz123456/edit',
      );

      expect(fetched.usedAuthentication, isFalse);
      expect(fetched.plainText, contains('SFO - LHR 2026 Nov'));
    });

    test('detects private Google Doc HTML login redirect and throws authRequired', () async {
      final mockClient = MockClient((http.Request req) async {
        return http.Response(
          '<!doctype html><html><body>Sign in - Google Accounts</body></html>',
          200,
          headers: const <String, String>{'content-type': 'text/html'},
        );
      });

      final service = GoogleDocsFeedService(client: mockClient);
      await expectLater(
        () => service.fetchFromUrl(
          'https://docs.google.com/document/d/AbCdEfGhIjKlMnOpQrStUvWxYz123456/edit',
        ),
        throwsA(
          isA<GoogleFeedException>().having(
            (e) => e.code,
            'code',
            GoogleFeedErrorCode.authRequired,
          ),
        ),
      );
    });

    test('fetches private Google Doc via Docs API v1 when Bearer token is supplied', () async {
      final mockClient = MockClient((http.Request req) async {
        expect(req.url.host, 'docs.googleapis.com');
        expect(req.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'title': 'My Trips',
            'body': <String, dynamic>{
              'content': <dynamic>[
                <String, dynamic>{
                  'paragraph': <String, dynamic>{
                    'elements': <dynamic>[
                      <String, dynamic>{
                        'textRun': <String, dynamic>{
                          'content': 'SFO - MEX 2026 Jan\n',
                        },
                      },
                    ],
                  },
                },
              ],
            },
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      });

      final service = GoogleDocsFeedService(client: mockClient);
      final fetched = await service.fetchFromUrl(
        'https://docs.google.com/document/d/AbCdEfGhIjKlMnOpQrStUvWxYz123456/edit',
        bearerToken: 'test-token',
      );

      expect(fetched.usedAuthentication, isTrue);
      expect(fetched.documentTitle, 'My Trips');
      expect(fetched.plainText.trim(), 'SFO - MEX 2026 Jan');
    });

    test('surfaces clear Keep restriction error when no Enterprise token is provided', () async {
      final service = GoogleDocsFeedService(
        client: MockClient((_) async => http.Response('', 500)),
      );
      await expectLater(
        () => service.fetchFromUrl(
          'https://keep.google.com/#NOTE/1ExampleKeepNoteId_abc123XYZ',
        ),
        throwsA(
          isA<GoogleFeedException>().having(
            (e) => e.code,
            'code',
            GoogleFeedErrorCode.keepConsumerApiRestricted,
          ),
        ),
      );
    });
  });

  group('FlightFileDecoder', () {
    test('decodes DOCX archive (Google Drive export) cleanly into flight lines', () {
      const documentXml = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:r><w:t>Flights</w:t></w:r></w:p>
    <w:p><w:r><w:t>SFO - PTY 2026 Nov</w:t></w:r></w:p>
    <w:p><w:r><w:t>PTY - SFO 2026 Dec</w:t></w:r></w:p>
  </w:body>
</w:document>
''';
      final archive = Archive()
        ..addFile(
          ArchiveFile(
            'word/document.xml',
            utf8.encode(documentXml).length,
            utf8.encode(documentXml),
          ),
        );
      final docxBytes = Uint8List.fromList(ZipEncoder().encode(archive));

      final extracted = FlightFileDecoder.decode(
        docxBytes,
        fileName: 'Flights.docx',
      );
      expect(extracted, contains('SFO - PTY 2026 Nov'));
      expect(extracted, contains('PTY - SFO 2026 Dec'));

      const importer = FlightNotesImporter();
      final parsed = importer.parse(
        extracted,
        nowUtc: DateTime.utc(2026, 12, 23),
      );
      expect(parsed.flights, hasLength(2));
    });

    test('rejects PDF with actionable FormatException', () {
      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 ...'));
      expect(
        () => FlightFileDecoder.decode(pdfBytes, fileName: 'Flights.pdf'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
