import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:radyo_avcisi/models/language_station.dart';
import 'package:radyo_avcisi/services/radio_browser_service.dart';

void main() {
  test(
    'Dil listesi yalnızca seçili dili kabul eder ve konuşmayı öne çıkarır',
    () async {
      Map<String, dynamic> row(
        String id,
        String languages,
        String country,
        String tags,
      ) => {
        'name': id,
        'url_resolved': 'https://example.test/$id',
        'language': languages,
        'countrycode': country,
        'codec': 'MP3',
        'lastcheckok': 1,
        'tags': tags,
      };
      final directory = RadioBrowserService(
        client: MockClient((r) async {
          expect(r.url.path, endsWith('/bylanguageexact/english'));
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                row('music', 'english', 'DE', 'music'),
                row('news', 'german, english', 'DE', 'news'),
                row('nolang', '', 'US', 'talk'),
                row('incorrect', 'old english', 'GB', 'talk'),
                row('bad', 'english', 'CA', 'talk')..['lastcheckok'] = 0,
                row('news', 'english', 'US', 'news'),
              ]),
            ),
            200,
          );
        }),
      );
      addTearDown(directory.dispose);
      expect(
        (await directory.languageStations(StudyLanguage.en)).map((s) => s.name),
        ['news', 'music'],
      );
    },
  );
}
