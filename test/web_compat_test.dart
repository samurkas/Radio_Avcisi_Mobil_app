import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:radyo_avcisi/models/language_station.dart';
import 'package:radyo_avcisi/services/radio_browser_service.dart';
import 'package:radyo_avcisi/services/stream_validator_service.dart';

void main() {
  test('StreamValidatorService on Web accepts direct HTTPS and rejects HTTP/playlists without network', () async {
    final validator = StreamValidatorService(isWebOverride: true);

    expect(
      await validator.validateStream(
        'https://icecast.radiofrance.fr/fip-midfi.mp3',
      ),
      isTrue,
    );
    expect(
      await validator.validateStream('http://insecure.example.test/radio.mp3'),
      isFalse,
    );
    expect(
      await validator.validateStream('https://example.test/stream.m3u8'),
      isFalse,
    );
    expect(
      await validator.validateStream('https://example.test/stream.m3u'),
      isFalse,
    );
    expect(
      await validator.validateStream('https://example.test/stream.pls'),
      isFalse,
    );
    expect(
      await validator.validateStream('https://example.test/stream.asx'),
      isFalse,
    );
    expect(
      await validator.validateStream('https://example.test/stream.xspf'),
      isFalse,
    );
  });

  test('StreamValidatorService with custom client runs full HTTP validation even when isWebOverride is false', () async {
    var called = false;
    final validator = StreamValidatorService(
      isWebOverride: false,
      openClient: () => MockClient.streaming((req, body) async {
        called = true;
        return http.StreamedResponse(
          Stream.value(const [1, 2, 3, 4]),
          200,
          headers: const {'content-type': 'audio/mpeg'},
        );
      }),
    );

    expect(
      await validator.validateStream('https://example.test/live.mp3'),
      isTrue,
    );
    expect(called, isTrue);
  });

  test('RadioBrowserService queries mirrors cleanly after DNS helper extraction', () async {
    final service = RadioBrowserService(
      client: MockClient((req) async {
        expect(req.url.path, contains('bylanguageexact/french'));
        return http.Response(
          jsonEncode([
            {
              'name': 'FIP Paris',
              'url_resolved': 'https://icecast.radiofrance.fr/fip-midfi.mp3',
              'countrycode': 'FR',
              'language': 'french',
              'tags': 'jazz,culture',
              'codec': 'MP3',
              'lastcheckok': 1,
            },
          ]),
          200,
        );
      }),
    );

    final stations = await service.languageStations(StudyLanguage.fr);
    expect(stations.length, 1);
    expect(stations.first.name, 'FIP Paris');
    service.dispose();
  });
}
