import 'scale_result.dart';

class Mismatch {
  final String input;
  final String outputA;
  final String outputB;
  final int roundNumber;

  const Mismatch({
    required this.input,
    required this.outputA,
    required this.outputB,
    required this.roundNumber,
  });
}

class BruteForceResult {
  final List<Mismatch> mismatches;
  final int roundsCompleted;
  final Verdict verdict;
  final String? errorMessage;

  const BruteForceResult({
    required this.mismatches,
    required this.roundsCompleted,
    required this.verdict,
    this.errorMessage,
  });

  bool get hasMismatches => mismatches.isNotEmpty;
}
