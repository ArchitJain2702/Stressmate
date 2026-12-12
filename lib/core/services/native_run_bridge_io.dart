import 'dart:io';
import '../models/scale_result.dart';
import '../models/brute_force_result.dart';
import 'brute_force_comparator.dart';
import 'constraint_parser.dart';
import 'scaling_runner.dart';
import 'generators/base_generator.dart';
import 'generators/arrays_generator.dart';
import 'generators/graphs_unweighted_generator.dart';
import 'generators/graphs_weighted_generator.dart';
import 'generators/trees_generator.dart';
import 'generators/strings_generator.dart';
import 'generators/number_theory_generator.dart';
import 'generators/sorting_generator.dart';
import 'generators/dp1d_generator.dart';
import 'generators/dp2d_generator.dart';
import 'generators/segment_trees_generator.dart';
import 'generators/stacks_generator.dart';
import 'generators/binary_search_generator.dart';
import 'generators/hashing_generator.dart';
import 'generators/heaps_generator.dart';
import 'generators/backtracking_generator.dart';
import 'generators/geometry_generator.dart';
import 'generators/tries_generator.dart';

class NativeRunOutput {
  final List<ProfileResult> profiles;
  final BruteForceResult? bruteForceResult;
  const NativeRunOutput(this.profiles, this.bruteForceResult);
}

class NativeRunBridge {
  static final Map<String, AdversarialGenerator> _generators = {
    'Arrays': ArraysGenerator(),
    'Graphs (Unweighted)': GraphsUnweightedGenerator(),
    'Graphs (Weighted)': GraphsWeightedGenerator(),
    'Trees': TreesGenerator(),
    'Strings': StringsGenerator(),
    'Number Theory': NumberTheoryGenerator(),
    'Sorting': SortingGenerator(),
    'DP (1D)': Dp1dGenerator(),
    'DP (2D)': Dp2dGenerator(),
    'Segment Trees': SegmentTreesGenerator(),
    'Stacks/Queues': StacksGenerator(),
    'Binary Search': BinarySearchGenerator(),
    'Hashing': HashingGenerator(),
    'Heaps': HeapsGenerator(),
    'Backtracking': BacktrackingGenerator(),
    'Geometry': GeometryGenerator(),
    'Tries': TriesGenerator(),
  };

  Future<NativeRunOutput> run({
    required String code,
    required Map<String, VariableInfo> constraints,
    required Set<String> categories,
    required Set<String> selectedProfiles,
    required double timeLimitSeconds,
    required bool bruteEnabled,
    required String bruteCode,
    required void Function(String status) onStatus,
  }) async {
    final runner = ScalingRunner();
    Directory? execDir;
    final results = <ProfileResult>[];
    BruteForceResult? bruteResult;
    try {
      onStatus('Compiling C++…');
      execDir = await runner.compileCode(code);
      final timeLimit = Duration(
        milliseconds: (timeLimitSeconds * 1000).round(),
      );
      for (final category in categories) {
        final generator = _generators[category];
        if (generator == null) continue;
        for (final profile in generator.profiles) {
          if (selectedProfiles.isNotEmpty &&
              !selectedProfiles.contains('$category::${profile.name}'))
            continue;
          onStatus('Running ${profile.name}…');
          final scaleResults = await runner
              .runProfileScaling(
                execDir: execDir,
                generator: generator,
                profile: profile,
                constraints: constraints,
                timeLimit: timeLimit,
              )
              .toList();
          results.add(
            ProfileResult(
              profileName: profile.name,
              description: profile.description,
              scaleResults: scaleResults,
              worstVerdict: scaleResults.fold(
                Verdict.safe,
                (worst, item) => _severity(item.verdict) > _severity(worst)
                    ? item.verdict
                    : worst,
              ),
            ),
          );
        }
      }

      if (bruteEnabled &&
          bruteCode.trim().isNotEmpty &&
          categories.isNotEmpty) {
        final category = categories.first;
        final generator = _generators[category];
        if (generator != null && generator.profiles.isNotEmpty) {
          onStatus('Compiling brute-force solution…');
          final comparator = BruteForceComparator();
          Directory? optimizedDir;
          Directory? bruteDir;
          try {
            final dirs = await comparator.compileBoth(code, bruteCode);
            optimizedDir = dirs['opt'];
            bruteDir = dirs['brute'];
            final profile = generator.profiles.first;
            bruteResult = await comparator.compare(
              optDir: optimizedDir!,
              bruteDir: bruteDir!,
              constraints: constraints,
              timeLimit: timeLimit,
              inputGenerator: (n, t, degenerate) {
                final local = Map<String, VariableInfo>.from(constraints)
                  ..['n'] = VariableInfo(name: 'n', minVal: 1, maxVal: n)
                  ..['t'] = VariableInfo(
                    name: 't',
                    minVal: 1,
                    maxVal: t,
                    isTestCaseCount: true,
                  );
                return generator.generate(profile, local);
              },
              onProgress: (round, total) =>
                  onStatus('Brute-force comparison: $round/$total'),
            );
          } finally {
            if (optimizedDir != null) comparator.cleanup(optimizedDir);
            if (bruteDir != null) comparator.cleanup(bruteDir);
          }
        }
      }
    } finally {
      if (execDir != null) runner.cleanup(execDir);
    }
    return NativeRunOutput(results, bruteResult);
  }

  static int _severity(Verdict verdict) => switch (verdict) {
    Verdict.safe => 0,
    Verdict.risky => 1,
    Verdict.tle => 2,
    Verdict.wrongAnswer => 3,
    Verdict.memoryLimit => 4,
    Verdict.crash => 5,
    Verdict.compilationError => 6,
  };
}
