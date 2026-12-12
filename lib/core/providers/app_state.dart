import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/scale_result.dart';
import '../services/constraint_parser.dart';
import '../services/static_scanner.dart';
import '../services/complexity_fitter.dart';
import '../services/verdict_system.dart';
import '../models/brute_force_result.dart';

part 'app_state.g.dart';

// ---------------------------------------------------------------------------
// Phase 1–3 providers (unchanged)
// ---------------------------------------------------------------------------

@Riverpod(keepAlive: true)
class CodeInput extends _$CodeInput {
  @override
  String build() => '';

  void updateCode(String code) => state = code;
}

@Riverpod(keepAlive: true)
class ConstraintInput extends _$ConstraintInput {
  @override
  String build() => '';

  void updateConstraints(String constraints) => state = constraints;
}

@riverpod
class ParsedConstraints extends _$ParsedConstraints {
  @override
  Map<String, VariableInfo> build() {
    final raw = ref.watch(constraintInputProvider);
    try {
      return ConstraintParser().parse(raw);
    } on FormatException {
      return const {};
    }
  }
}

@riverpod
class SelectedCategories extends _$SelectedCategories {
  @override
  Set<String> build() => {};

  void toggleCategory(String category) {
    if (state.contains(category)) {
      state = {...state}..remove(category);
    } else {
      state = {...state, category};
    }
  }
}

@riverpod
class SelectedProfiles extends _$SelectedProfiles {
  @override
  Set<String> build() => {};

  void toggleProfile(String profileKey) {
    if (state.contains(profileKey)) {
      state = {...state}..remove(profileKey);
    } else {
      state = {...state, profileKey};
    }
  }

  void clear() => state = {};
}

@riverpod
class ExecutionStatus extends _$ExecutionStatus {
  @override
  String build() => 'Idle';

  void setStatus(String status) => state = status;
}

@riverpod
class ScanFindings extends _$ScanFindings {
  @override
  List<ScanFinding> build() {
    final code = ref.watch(codeInputProvider);
    final constraints = ref.watch(parsedConstraintsProvider);
    if (code.isEmpty) return [];
    return CodeScanner().scan(code, constraints);
  }
}

// ---------------------------------------------------------------------------
// Phase 6 providers
// ---------------------------------------------------------------------------

/// Holds the time limit chosen by the user (in seconds). Default: 2.0s.
@riverpod
class TimeLimit extends _$TimeLimit {
  @override
  double build() => 2.0;

  void setLimit(double seconds) => state = seconds;
}

/// Holds the brute-force code entered by the user.
@Riverpod(keepAlive: true)
class BruteCode extends _$BruteCode {
  @override
  String build() => '';

  void updateCode(String code) => state = code;
}

/// Whether brute-force comparison is enabled.
@riverpod
class BruteForceEnabled extends _$BruteForceEnabled {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// The scaling profile results accumulated during a run.
/// Written to by the run orchestrator in EditorPanel.
@riverpod
class RunResults extends _$RunResults {
  @override
  List<ProfileResult> build() => const [];

  void setResults(List<ProfileResult> results) => state = results;
  void addResult(ProfileResult result) => state = [...state, result];
  void clear() => state = const [];
}

/// Whether a stress test is currently running.
@riverpod
class IsRunning extends _$IsRunning {
  @override
  bool build() => false;

  void setRunning(bool running) => state = running;
}

/// Brute force mismatch results. Set after BruteForceComparator finishes.
@riverpod
class BruteForceResultState extends _$BruteForceResultState {
  @override
  BruteForceResult? build() => null;

  void setResult(BruteForceResult? result) => state = result;
}

/// Derived: computed verdict from scaling + brute force results.
@riverpod
VerdictDetails computedVerdict(ComputedVerdictRef ref) {
  final results = ref.watch(runResultsProvider);
  final bfResult = ref.watch(bruteForceResultStateProvider);
  final timeLimitSec = ref.watch(timeLimitProvider);

  if (results.isEmpty) {
    return const VerdictDetails(
      verdict: OverallVerdict.pending,
      explanation: 'Run a stress test to see results.',
    );
  }

  final constraints = ref.watch(parsedConstraintsProvider);
  final maxN = constraints['n']?.maxVal ?? 0;

  int? extrapolatedTimeMs;
  if (maxN > 0) {
    final fit = ref.watch(computedComplexityProvider);
    if (fit != null && fit.isClear) {
      extrapolatedTimeMs = ComplexityFitter().extrapolate(fit, maxN).round();
    }
  }

  return VerdictSystem().computeVerdict(
    profileResults: results,
    timeLimit: Duration(milliseconds: (timeLimitSec * 1000).round()),
    hasBruteForceErrors: bfResult?.hasMismatches ?? false,
    extrapolatedTimeMs: extrapolatedTimeMs,
  );
}

/// Derived: complexity fit from the SAFE scale results across all profiles.
@riverpod
FitResult? computedComplexity(ComputedComplexityRef ref) {
  final results = ref.watch(runResultsProvider);
  if (results.isEmpty) return null;

  // Aggregate safe results: for each scale point (n), take the median time
  // across all profiles that were safe at that n.
  final Map<int, List<int>> byN = {};
  for (final profile in results) {
    for (final scale in profile.scaleResults) {
      if (scale.verdict == Verdict.safe) {
        byN.putIfAbsent(scale.n, () => []).add(scale.timeMs);
      }
    }
  }

  if (byN.length < 2) return null;

  final sortedNs = byN.keys.toList()..sort();
  final ns = sortedNs;
  final times = sortedNs.map((n) {
    final list = byN[n]!..sort();
    return list[list.length ~/ 2].toDouble(); // median
  }).toList();

  return ComplexityFitter().fit(ns, times);
}
