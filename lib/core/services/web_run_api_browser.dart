import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

class WebRunApi {
  static const configuredBaseUrl = String.fromEnvironment(
    'STRESSMATE_API_URL',
    defaultValue: 'https://stressmate-api.onrender.com',
  );

  String get baseUrl =>
      configuredBaseUrl.trim().replaceFirst(RegExp(r'/$'), '');

  Future<Map<String, dynamic>> startRun(Map<String, dynamic> payload) =>
      _request('/api/v1/runs', method: 'POST', payload: payload);

  Future<Map<String, dynamic>> getRun(String runId) =>
      _request('/api/v1/runs/$runId');

  Future<Map<String, dynamic>> getConfig() => _request('/api/v1/config');

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? payload,
  }) async {
    if (baseUrl.isEmpty) {
      throw Exception(
        'Web execution is not configured. Set STRESSMATE_API_URL when building the app.',
      );
    }
    final request = html.HttpRequest();
    final completer = Completer<Map<String, dynamic>>();
    request
      ..open(method, '$baseUrl$path')
      ..timeout = const Duration(seconds: 30).inMilliseconds
      ..setRequestHeader('Accept', 'application/json');
    if (payload != null) {
      request.setRequestHeader('Content-Type', 'application/json');
    }
    request.onLoad.listen((_) {
      final status = request.status ?? 0;
      final body = request.responseText ?? '';
      Map<String, dynamic> decoded;
      try {
        decoded = (jsonDecode(body) as Map).cast<String, dynamic>();
      } catch (_) {
        decoded = {'error': 'Runner returned an invalid response.'};
      }
      if (status < 200 || status >= 300) {
        completer.completeError(
          Exception(decoded['error'] ?? 'Runner request failed ($status).'),
        );
      } else {
        completer.complete(decoded);
      }
    });
    request.onError.listen((_) {
      if (!completer.isCompleted)
        completer.completeError(
          Exception('Could not reach the StressMate runner.'),
        );
    });
    request.onTimeout.listen((_) {
      if (!completer.isCompleted)
        completer.completeError(
          Exception('StressMate runner request timed out.'),
        );
    });
    request.send(payload == null ? null : jsonEncode(payload));
    return completer.future;
  }
}
