import '../models/scale_result.dart';

/// Overall verdict for a stress test run, combining scaling + brute force results.
enum OverallVerdict {
  safe('SAFE', 'All tests pass, well within time limit'),
  risky('RISKY', 'All tests pass, but some are close to the time limit'),
  tle('TLE', 'At least one test exceeds the time limit'),
  crash('CRASH', 'Runtime error detected'),
  memoryLimit('MLE', 'Memory limit exceeded'),
  bug('BUG', 'Brute force mismatch — wrong answer detected'),
  bugAndTle('BUG+TLE', 'Both wrong answers and TLE detected'),
  compilationError('CE', 'Compilation error'),
  pending('PENDING', 'Analysis not yet run');

  const OverallVerdict(this.label, this.description);

  final String label;
  final String description;
}

class VerdictDetails {
  final OverallVerdict verdict;
  final String explanation;
  final int safeCount;
  final int riskyCount;
  final int tleCount;
  final int crashCount;
  final int memoryLimitCount;
  final int totalProfiles;
  final bool hasBugs;

  const VerdictDetails({
    required this.verdict,
    required this.explanation,
    this.safeCount = 0,
    this.riskyCount = 0,
    this.tleCount = 0,
    this.crashCount = 0,
    this.memoryLimitCount = 0,
    this.totalProfiles = 0,
    this.hasBugs = false,
  });
}

class VerdictSystem {
  /// Compute verdict from scaling results and optional brute force result.
  ///
  /// Rules:
  /// - SAFE:  all pass, worst < 70% of TL → green
  /// - RISKY: all pass, at least one 70–100% of TL → yellow
  /// - TLE:   at least one exceeds TL → red
  /// - CRASH: runtime error/killed → dark red
  /// - BUG:   brute force mismatch → orange
  /// - BUG+TLE: both → purple
  VerdictDetails computeVerdict({
    required List<ProfileResult> profileResults,
    required Duration timeLimit,
    bool hasBruteForceErrors = false,
    int? extrapolatedTimeMs,
  }) {
    if (profileResults.isEmpty) {
      return const VerdictDetails(
        verdict: OverallVerdict.pending,
        explanation: 'No results to analyze.',
      );
    }

    int safeCount = 0;
    int riskyCount = 0;
    int tleCount = 0;
    int crashCount = 0;
    int memoryLimitCount = 0;
    int wrongAnswerCount = 0;
    bool hasCompileError = false;

    final timeLimitMs = timeLimit.inMilliseconds;
    final riskyThreshold = (timeLimitMs * 0.70).round();

    for (final profile in profileResults) {
      switch (profile.worstVerdict) {
        case Verdict.safe:
          // Check if any scale result is in the risky zone (70-100% of TL)
          final worstTime = profile.scaleResults.fold<int>(
            0,
            (max, r) => r.timeMs > max ? r.timeMs : max,
          );
          if (worstTime >= riskyThreshold) {
            riskyCount++;
          } else {
            safeCount++;
          }
          break;
        case Verdict.risky:
          riskyCount++;
          break;
        case Verdict.tle:
          tleCount++;
          break;
        case Verdict.crash:
          crashCount++;
          break;
        case Verdict.memoryLimit:
          memoryLimitCount++;
          break;
        case Verdict.compilationError:
          hasCompileError = true;
          break;
        case Verdict.wrongAnswer:
          wrongAnswerCount++;
          break;
      }
    }

    final total = profileResults.length;

    if (hasCompileError) {
      return VerdictDetails(
        verdict: OverallVerdict.compilationError,
        explanation: 'Code failed to compile.',
        totalProfiles: total,
      );
    }

    if (crashCount > 0) {
      return VerdictDetails(
        verdict: OverallVerdict.crash,
        explanation: '$crashCount/$total profile(s) crashed at runtime.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        memoryLimitCount: memoryLimitCount,
        totalProfiles: total,
        hasBugs: hasBruteForceErrors,
      );
    }

    if (memoryLimitCount > 0) {
      return VerdictDetails(
        verdict: OverallVerdict.memoryLimit,
        explanation: '$memoryLimitCount profile(s) exceeded the memory limit.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        memoryLimitCount: memoryLimitCount,
        totalProfiles: total,
      );
    }

    final hasTle = tleCount > 0;
    final hasBugs = hasBruteForceErrors || wrongAnswerCount > 0;

    if (hasBugs && hasTle) {
      return VerdictDetails(
        verdict: OverallVerdict.bugAndTle,
        explanation:
            'Wrong answers detected AND $tleCount/$total profile(s) TLE.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        totalProfiles: total,
        hasBugs: true,
      );
    }

    if (hasBugs) {
      return VerdictDetails(
        verdict: OverallVerdict.bug,
        explanation: 'Brute force comparison found wrong answers.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        totalProfiles: total,
        hasBugs: true,
      );
    }

    if (hasTle) {
      return VerdictDetails(
        verdict: OverallVerdict.tle,
        explanation: '$tleCount/$total profile(s) exceeded the time limit.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        totalProfiles: total,
      );
    }

    if (extrapolatedTimeMs != null && extrapolatedTimeMs >= timeLimitMs) {
      return VerdictDetails(
        verdict: OverallVerdict.tle,
        explanation:
            'Extrapolated runtime (${extrapolatedTimeMs}ms) exceeds the time limit at maximum constraints. TLE is highly likely.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount + 1, // Treat extrapolation as a TLE for stats
        crashCount: crashCount,
        totalProfiles: total,
      );
    }

    if (extrapolatedTimeMs != null && extrapolatedTimeMs >= riskyThreshold) {
      return VerdictDetails(
        verdict: OverallVerdict.risky,
        explanation:
            'Extrapolated runtime (${extrapolatedTimeMs}ms) is close to the time limit. Could TLE on slower judges.',
        safeCount: safeCount,
        riskyCount: riskyCount + 1,
        tleCount: tleCount,
        crashCount: crashCount,
        totalProfiles: total,
      );
    }

    if (riskyCount > 0) {
      return VerdictDetails(
        verdict: OverallVerdict.risky,
        explanation:
            '$riskyCount/$total profile(s) within 70-100% of time limit. Could TLE on slower judges.',
        safeCount: safeCount,
        riskyCount: riskyCount,
        tleCount: tleCount,
        crashCount: crashCount,
        totalProfiles: total,
      );
    }

    return VerdictDetails(
      verdict: OverallVerdict.safe,
      explanation: 'All $total profile(s) pass well within the time limit.',
      safeCount: safeCount,
      riskyCount: riskyCount,
      tleCount: tleCount,
      crashCount: crashCount,
      totalProfiles: total,
    );
  }
}
