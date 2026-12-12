class WebRunApi {
  Future<Map<String, dynamic>> startRun(Map<String, dynamic> payload) async =>
      throw UnsupportedError('The web runner is only available in a browser.');

  Future<Map<String, dynamic>> getRun(String runId) async =>
      throw UnsupportedError('The web runner is only available in a browser.');

  Future<Map<String, dynamic>> getConfig() async =>
      throw UnsupportedError('The web runner is only available in a browser.');

  String get baseUrl => '';
}
