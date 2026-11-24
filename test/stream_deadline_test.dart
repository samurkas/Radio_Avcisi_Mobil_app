import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:radyo_avcisi/services/stream_validator_service.dart';

class _Feed extends http.BaseClient {
  _Feed(this.headerDelay, this.audioDelay);
  final Duration headerDelay;
  final Duration audioDelay;
  bool closed = false;
  late final stream = StreamController<List<int>>();
  Timer? sendAudio;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await Future<void>.delayed(headerDelay);
    sendAudio = Timer(audioDelay, () => stream.add([1, 2]));
    return http.StreamedResponse(stream.stream, 200,
        headers: {'content-type': 'audio/mpeg'});
  }

  @override
  void close() {
    closed = true;
    sendAudio?.cancel();
    unawaited(stream.close());
  }
}

void main() {
  test('Headers and first audio share the two-second deadline', () async {
    final feed = _Feed(
        const Duration(milliseconds: 1200), const Duration(milliseconds: 1200));
    final probe = StreamValidatorService(openClient: () => feed);
    expect(await probe.validateStream('https://example.test/live'), isFalse);
    expect(feed.closed, isTrue);
  });

  test('A healthy audio stream is accepted and the probe is closed', () async {
    final feed = _Feed(Duration.zero, Duration.zero);
    final probe = StreamValidatorService(openClient: () => feed);
    expect(await probe.validateStream('https://example.test/live'), isTrue);
    expect(feed.closed, isTrue);
  });
}
