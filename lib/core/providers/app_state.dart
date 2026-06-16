import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/scale_result.dart';
import '../services/constraint_parser.dart';
import '../services/static_scanner.dart';
import '../services/complexity_fitter.dart';
import '../services/verdict_system.dart';
import '../services/brute_force_comparator.dart';

part 'app_state.g.dart';

// ---------------------------------------------------------------------------
// Phase 1–3 providers (unchanged)
// ---------------------------------------------------------------------------

@riverpod
class CodeInput extends _$CodeInput {
  @override
  String build() => '';

  void updateCode(String code) => state = code;
}

@riverpod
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
    return ConstraintParser().parse(raw);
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

/// Holds the time limit chosen by the user (in seconds). Default: 2s.
@riverpod
class TimeLimitSeconds extends _$TimeLimitSeconds {
  @override
  int build() => 2;

  void setLimit(int seconds) => state = seconds;
}

/// Holds the brute-force code entered by the user.
@riverpod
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
  final timeLimitSec = ref.watch(timeLimitSecondsProvider);

  if (results.isEmpty) {
    return const VerdictDetails(
      verdict: OverallVerdict.pending,
      explanation: 'Run a stress test to see results.',
    );
  }

  return VerdictSystem().computeVerdict(
    profileResults: results,
    timeLimit: Duration(seconds: timeLimitSec),
    hasBruteForceErrors: bfResult?.hasMismatches ?? false,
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
