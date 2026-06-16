import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/providers/app_state.dart';
import '../core/services/scaling_runner.dart';
import '../core/services/brute_force_comparator.dart';
import '../core/services/generators/base_generator.dart';
import '../core/services/generators/arrays_generator.dart';
import '../core/services/generators/graphs_unweighted_generator.dart';
import '../core/services/generators/graphs_weighted_generator.dart';
import '../core/services/generators/trees_generator.dart';
import '../core/services/generators/strings_generator.dart';
import '../core/services/generators/number_theory_generator.dart';
import '../core/services/generators/sorting_generator.dart';
import '../core/services/generators/dp1d_generator.dart';
import '../core/services/generators/dp2d_generator.dart';
import '../core/services/generators/segment_trees_generator.dart';
import '../core/services/generators/stacks_generator.dart';
import '../core/services/generators/binary_search_generator.dart';
import '../core/services/generators/hashing_generator.dart';
import '../core/services/generators/heaps_generator.dart';
import '../core/services/generators/backtracking_generator.dart';
import '../core/services/generators/geometry_generator.dart';
import '../core/services/generators/tries_generator.dart';
import '../core/models/scale_result.dart';

/// Maps category display name → generator instance
final Map<String, AdversarialGenerator> _generatorRegistry = {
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

class EditorPanel extends ConsumerStatefulWidget {
  const EditorPanel({super.key});

  @override
  ConsumerState<EditorPanel> createState() => _EditorPanelState();
}

class _EditorPanelState extends ConsumerState<EditorPanel>
    with SingleTickerProviderStateMixin {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _constraintsController = TextEditingController();
  final TextEditingController _bruteController = TextEditingController();
  late final TabController _tabController;

  final List<String> _categories = [
    'Arrays',
    'Graphs (Unweighted)',
    'Graphs (Weighted)',
    'Trees',
    'Strings',
    'Number Theory',
    'Sorting',
    'DP (1D)',
    'DP (2D)',
    'Segment Trees',
    'Stacks/Queues',
    'Binary Search',
    'Hashing',
    'Heaps',
    'Backtracking',
    'Geometry',
    'Tries',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _codeController.addListener(() {
      ref.read(codeInputProvider.notifier).updateCode(_codeController.text);
    });
    _constraintsController.addListener(() {
      ref
          .read(constraintInputProvider.notifier)
          .updateConstraints(_constraintsController.text);
    });
    _bruteController.addListener(() {
      ref.read(bruteCodeProvider.notifier).updateCode(_bruteController.text);
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _constraintsController.dispose();
    _bruteController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Run orchestrator
  // ---------------------------------------------------------------------------

  Future<void> _runStressTest() async {
    final isRunning = ref.read(isRunningProvider);
    if (isRunning) return;

    final code = ref.read(codeInputProvider);
    final constraints = ref.read(parsedConstraintsProvider);
    final selectedCategories = ref.read(selectedCategoriesProvider);
    final timeLimitSec = ref.read(timeLimitSecondsProvider);
    final bruteEnabled = ref.read(bruteForceEnabledProvider);
    final bruteCode = ref.read(bruteCodeProvider);

    if (code.trim().isEmpty) {
      _showSnack('Please enter your C++ solution first.');
      return;
    }
    if (selectedCategories.isEmpty) {
      _showSnack('Please select at least one DSA category.');
      return;
    }

    ref.read(runResultsProvider.notifier).clear();
    ref.read(bruteForceResultStateProvider.notifier).setResult(null);
    ref.read(isRunningProvider.notifier).setRunning(true);
    ref.read(executionStatusProvider.notifier).setStatus('Compiling...');

    if (kIsWeb) {
      await _runDemoMode(selectedCategories, bruteEnabled, bruteCode);
      return;
    }

    final runner = ScalingRunner();
    Directory? execDir;

    try {
      // 1. Compile optimized solution
      execDir = await runner.compileCode(code);
      ref
          .read(executionStatusProvider.notifier)
          .setStatus('Running profiles...');

      // 2. For each selected category, run all profiles
      for (final catName in selectedCategories) {
        final generator = _generatorRegistry[catName];
        if (generator == null) continue;

        for (final profile in generator.profiles) {
          ref.read(executionStatusProvider.notifier).setStatus(
              'Running: ${profile.name}');

          final scaleResults = <ScaleResult>[];
          await runner
              .runProfileScaling(
                execDir: execDir,
                generator: generator,
                profile: profile,
                constraints: constraints,
                timeLimit: Duration(seconds: timeLimitSec),
              )
              .forEach((r) => scaleResults.add(r));

          // Compute worst verdict for this profile
          Verdict worst = Verdict.safe;
          for (final r in scaleResults) {
            if (_verdictSeverity(r.verdict) > _verdictSeverity(worst)) {
              worst = r.verdict;
            }
          }

          final profileResult = ProfileResult(
            profileName: profile.name,
            description: profile.description,
            scaleResults: scaleResults,
            worstVerdict: worst,
          );

          ref.read(runResultsProvider.notifier).addResult(profileResult);
        }
      }

      // 3. Brute force comparison (optional)
      if (bruteEnabled && bruteCode.trim().isNotEmpty) {
        ref
            .read(executionStatusProvider.notifier)
            .setStatus('Running brute force comparison...');

        final comparator = BruteForceComparator();
        Directory? bruteDir;
        Directory? optDir2;

        try {
          final dirs = await comparator.compileBoth(code, bruteCode);
          optDir2 = dirs['opt']!;
          bruteDir = dirs['brute']!;

          final firstCat = selectedCategories.first;
          final gen = _generatorRegistry[firstCat]!;
          final profile = gen.profiles.first;

          final bfResult = await comparator.compare(
            optDir: optDir2,
            bruteDir: bruteDir,
            constraints: constraints,
            inputGenerator: (n, t, degenerate) =>
                gen.generate(profile, {
                  ...constraints,
                }),
            onProgress: (round, total) {
              if (round % 100 == 0) {
                ref
                    .read(executionStatusProvider.notifier)
                    .setStatus('Brute force: $round/$total rounds');
              }
            },
          );

          ref
              .read(bruteForceResultStateProvider.notifier)
              .setResult(bfResult);
        } on Exception catch (e) {
          ref.read(executionStatusProvider.notifier).setStatus(
              'Brute force error: $e');
        } finally {
          if (optDir2 != null) comparator.cleanup(optDir2);
          if (bruteDir != null) comparator.cleanup(bruteDir);
        }
      }

      ref.read(executionStatusProvider.notifier).setStatus('Done ✓');
    } on Exception catch (e) {
      ref.read(executionStatusProvider.notifier).setStatus('Error: $e');
    } finally {
      if (execDir != null) runner.cleanup(execDir);
      ref.read(isRunningProvider.notifier).setRunning(false);
    }
  }

  Future<void> _runDemoMode(Set<String> selectedCategories, bool bruteEnabled, String bruteCode) async {
    ref.read(executionStatusProvider.notifier).setStatus('Running Demo Mode (Web)...');
    await Future.delayed(const Duration(seconds: 1));

    for (final catName in selectedCategories) {
      final generator = _generatorRegistry[catName];
      if (generator == null) continue;

      for (final profile in generator.profiles) {
        ref.read(executionStatusProvider.notifier).setStatus('Running: ${profile.name}');
        await Future.delayed(const Duration(milliseconds: 300));
        
        final scaleResults = <ScaleResult>[
          ScaleResult(n: 100, timeMs: 1, verdict: Verdict.safe),
          ScaleResult(n: 500, timeMs: 3, verdict: Verdict.safe),
          ScaleResult(n: 1000, timeMs: 5, verdict: Verdict.safe),
          ScaleResult(n: 5000, timeMs: 25, verdict: Verdict.safe),
          ScaleResult(n: 10000, timeMs: 52, verdict: Verdict.safe),
          ScaleResult(n: 50000, timeMs: 260, verdict: Verdict.safe),
          ScaleResult(n: 100000, timeMs: 530, verdict: Verdict.safe),
        ];

        final profileResult = ProfileResult(
          profileName: profile.name,
          description: profile.description,
          scaleResults: scaleResults,
          worstVerdict: Verdict.safe,
        );

        ref.read(runResultsProvider.notifier).addResult(profileResult);
      }
    }

    if (bruteEnabled && bruteCode.trim().isNotEmpty) {
      ref.read(executionStatusProvider.notifier).setStatus('Running Demo Brute Force...');
      await Future.delayed(const Duration(seconds: 1));
      ref.read(bruteForceResultStateProvider.notifier).setResult(
        const BruteForceResult(
          mismatches: [],
          roundsCompleted: 1000,
          verdict: Verdict.safe,
        ),
      );
    }

    ref.read(executionStatusProvider.notifier).setStatus('Demo Mode Finished ✓');
    ref.read(isRunningProvider.notifier).setRunning(false);
  }

  int _verdictSeverity(Verdict v) {
    switch (v) {
      case Verdict.safe:
        return 0;
      case Verdict.risky:
        return 1;
      case Verdict.tle:
        return 2;
      case Verdict.wrongAnswer:
        return 3;
      case Verdict.memoryLimit:
        return 4;
      case Verdict.crash:
        return 5;
      case Verdict.compilationError:
        return 6;
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final selectedCategories = ref.watch(selectedCategoriesProvider);
    final isRunning = ref.watch(isRunningProvider);
    final bruteEnabled = ref.watch(bruteForceEnabledProvider);
    final timeLimitSec = ref.watch(timeLimitSecondsProvider);

    return Container(
      color: const Color(0xFF1E1E1E),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Code editor tab bar
          Container(
            color: const Color(0xFF252525),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF6C8EBF),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white38,
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: 'Solution'),
                Tab(text: 'Brute Force'),
              ],
            ),
          ),

          // Code editors
          Expanded(
            flex: 3,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Solution editor
                _buildCodeEditor(
                  controller: _codeController,
                  hint: '// Paste your optimised C++ solution here',
                ),
                // Brute force editor
                _buildCodeEditor(
                  controller: _bruteController,
                  hint: '// Paste a simple brute-force solution here',
                ),
              ],
            ),
          ),

          // Constraints
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Text(
              'Constraints',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70),
            ),
          ),
          Container(
            height: 80,
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            decoration: BoxDecoration(
              color: const Color(0xFF2D2D2D),
              borderRadius: BorderRadius.circular(6),
            ),
            child: TextField(
              controller: _constraintsController,
              maxLines: null,
              expands: true,
              style: GoogleFonts.jetBrainsMono(fontSize: 12),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(10),
                hintText: '1 <= t <= 100\n1 <= n <= 100000',
                hintStyle: TextStyle(color: Colors.white30, fontSize: 12),
              ),
            ),
          ),

          // Categories
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Text(
              'DSA Categories',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70),
            ),
          ),
          SizedBox(
            height: 100,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _categories.map((cat) {
                  final isSelected = selectedCategories.contains(cat);
                  return FilterChip(
                    label: Text(cat,
                        style: const TextStyle(fontSize: 12)),
                    selected: isSelected,
                    onSelected: (_) {
                      ref
                          .read(selectedCategoriesProvider.notifier)
                          .toggleCategory(cat);
                    },
                    selectedColor: const Color(0xFF6C8EBF).withOpacity(0.3),
                    checkmarkColor: const Color(0xFF6C8EBF),
                    side: BorderSide(
                      color: isSelected
                          ? const Color(0xFF6C8EBF)
                          : Colors.white24,
                    ),
                    backgroundColor: const Color(0xFF2A2A2A),
                    labelStyle: TextStyle(
                      color:
                          isSelected ? const Color(0xFF6C8EBF) : Colors.white70,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  );
                }).toList(),
              ),
            ),
          ),

          // Options row: time limit + brute toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Row(
              children: [
                // Time limit
                const Text('TL:',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(width: 6),
                DropdownButton<int>(
                  value: timeLimitSec,
                  dropdownColor: const Color(0xFF2A2A2A),
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 12),
                  underline: const SizedBox(),
                  items: [1, 2, 3, 4, 5]
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text('${s}s'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      ref
                          .read(timeLimitSecondsProvider.notifier)
                          .setLimit(val);
                    }
                  },
                ),
                const SizedBox(width: 16),
                // Brute force toggle
                const Text('Brute Force:',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
                Switch(
                  value: bruteEnabled,
                  onChanged: (_) {
                    ref
                        .read(bruteForceEnabledProvider.notifier)
                        .toggle();
                  },
                  activeColor: const Color(0xFF6C8EBF),
                ),
              ],
            ),
          ),

          // Run button
          Padding(
            padding: const EdgeInsets.all(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              child: ElevatedButton(
                onPressed: isRunning ? null : _runStressTest,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: isRunning
                      ? const Color(0xFF3A3A3A)
                      : const Color(0xFF6C8EBF),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF3A3A3A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isRunning
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white54,
                            ),
                          ),
                          SizedBox(width: 10),
                          Text('Running...', style: TextStyle(fontSize: 15)),
                        ],
                      )
                    : const Text(
                        '▶  RUN STRESS TEST',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeEditor({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      color: const Color(0xFF282C34),
      child: TextField(
        controller: controller,
        maxLines: null,
        expands: true,
        style: GoogleFonts.jetBrainsMono(
          fontSize: 13,
          color: const Color(0xFFABB2BF),
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(14),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
        ),
      ),
    );
  }
}
