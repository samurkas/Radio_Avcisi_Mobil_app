import 'dart:async';

import 'package:http/http.dart' as http;

import '../core/app_brand.dart';

class StreamValidatorService {
  static const Duration validationTimeout = Duration(milliseconds: 2000);

  final http.Client Function() _openClient;

  StreamValidatorService({http.Client Function()? openClient})
      : _openClient = openClient ?? http.Client.new;

  static bool isAudioContentType(String? contentType) {
    if (contentType == null || contentType.trim().isEmpty) return false;
    final lower = contentType.toLowerCase();
    return lower.contains('audio/') ||
        lower.contains('application/ogg') ||
        lower.contains('application/octet-stream');
  }

  Future<bool> validateStream(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return false;
    }

    final client = _openClient();
    final elapsed = Stopwatch()..start();
    StreamSubscription<List<int>>? subscription;

    try {
      final request = http.Request('GET', uri);
      request.headers.addAll(const {
        'User-Agent': '${AppBrand.userAgent} (StreamHealthCheck)',
        'Accept': 'audio/*, application/ogg;q=0.9, */*;q=0.1',
        'Icy-MetaData': '0',
      });

      final streamedResponse = await client
          .send(request)
          .timeout(validationTimeout);

      if (streamedResponse.statusCode < 200 ||
          streamedResponse.statusCode >= 300) {
        return false;
      }

      final contentType = streamedResponse.headers['content-type'];
      if (!isAudioContentType(contentType)) {
        return false;
      }

      final remaining = validationTimeout - elapsed.elapsed;
      if (remaining <= Duration.zero) {
        return false;
      }

      final firstChunkCompleter = Completer<bool>();
      subscription = streamedResponse.stream.listen(
        (chunk) {
          if (chunk.isNotEmpty && !firstChunkCompleter.isCompleted) {
            firstChunkCompleter.complete(true);
          }
        },
        onError: (_) {
          if (!firstChunkCompleter.isCompleted) {
            firstChunkCompleter.complete(false);
          }
        },
        onDone: () {
          if (!firstChunkCompleter.isCompleted) {
            firstChunkCompleter.complete(false);
          }
        },
        cancelOnError: true,
      );

      final receivedBytes = await firstChunkCompleter.future.timeout(
        remaining,
        onTimeout: () => false,
      );

      return receivedBytes;
    } catch (_) {
      return false;
    } finally {
      await subscription?.cancel();
      client.close();
    }
  }
}
