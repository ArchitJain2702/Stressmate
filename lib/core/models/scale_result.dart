enum Verdict {
  safe,
  risky,
  tle,
  memoryLimit,
  crash,
  wrongAnswer,
  compilationError,
}

class ScaleResult {
  final int n;
  final int timeMs;
  final Verdict verdict;
  final String? errorMsg;
  final String? breakingInput;
  final int? memoryKb;
  final bool inputTruncated;

  ScaleResult({
    required this.n,
    required this.timeMs,
    required this.verdict,
    this.errorMsg,
    this.breakingInput,
    this.memoryKb,
    this.inputTruncated = false,
  });
}

class ProfileResult {
  final String profileName;
  final String description;
  final List<ScaleResult> scaleResults;
  final Verdict worstVerdict;

  ProfileResult({
    required this.profileName,
    required this.description,
    required this.scaleResults,
    required this.worstVerdict,
  });
}
