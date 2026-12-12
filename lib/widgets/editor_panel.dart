import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/providers/app_state.dart';
import '../core/services/native_run_bridge.dart';
import '../core/services/web_run_api.dart';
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
import '../core/models/brute_force_result.dart';
import '../core/services/constraint_parser.dart';
import '../core/services/category_selector.dart';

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
    _codeController.text = ref.read(codeInputProvider);
    _constraintsController.text = ref.read(constraintInputProvider);
    _bruteController.text = ref.read(bruteCodeProvider);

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
    late final Map<String, VariableInfo> constraints;
    try {
      constraints = ConstraintParser().parse(_constraintsController.text);
    } on FormatException catch (error) {
      _showSnack(error.message);
      return;
    }
    if (!constraints.containsKey('n')) {
      _showSnack('Add a constraint for n, for example: 1 <= n <= 100000.');
      return;
    }
    final selectedCategories = ref.read(selectedCategoriesProvider);
    final timeLimitSec = ref.read(timeLimitProvider);
    final bruteEnabled = ref.read(bruteForceEnabledProvider);
    final bruteCode = ref.read(bruteCodeProvider);

    if (code.trim().isEmpty) {
      _showSnack('Please enter your C++ solution first.');
      return;
    }

    var activeCategories = Set<String>.from(selectedCategories);
    final inferred = CategorySelector.autoSelectCategories(code);
    activeCategories.addAll(inferred);
    for (var c in inferred) {
      if (!selectedCategories.contains(c)) {
        ref.read(selectedCategoriesProvider.notifier).toggleCategory(c);
      }
    }

    if (activeCategories.isEmpty) {
      _showSnack('Please select at least one DSA category.');
      return;
    }

    final selectedProfiles = ref.read(selectedProfilesProvider);
    final runProfiles =
        <
          ({
            String category,
            AdversarialGenerator generator,
            AdversarialProfile profile,
          })
        >[];
    for (final category in activeCategories) {
      final generator = _generatorRegistry[category];
      if (generator == null) continue;
      for (final profile in generator.profiles) {
        final key = '$category::${profile.name}';
        if (selectedProfiles.isEmpty || selectedProfiles.contains(key)) {
          runProfiles.add((
            category: category,
            generator: generator,
            profile: profile,
          ));
        }
      }
    }
    if (runProfiles.isEmpty) {
      _showSnack('Select one or more profiles to run.');
      return;
    }

    final maxN = constraints['n']?.maxVal ?? 100000;
    const scales = [
      100,
      500,
      1000,
      5000,
      10000,
      50000,
      100000,
      500000,
      1000000,
    ];
    final eligibleScales = scales.where((n) => n <= maxN).toList();
    if (eligibleScales.isEmpty) {
      _showSnack('The n constraint must allow a value of at least 100.');
      return;
    }
    final bruteCasesCount = bruteEnabled && bruteCode.trim().isNotEmpty ? 5 : 0;
    var submissionLimit = 50;
    if (kIsWeb) {
      try {
        submissionLimit =
            (await WebRunApi().getConfig())['maxSubmissions'] as int? ?? 50;
      } on Exception catch (error) {
        _showSnack(error.toString());
        return;
      }
    }
    final estimatedSubmissions =
        runProfiles.length * eligibleScales.length * 3 +
        bruteCasesCount * (kIsWeb ? 2 : 0);
    if (kIsWeb && estimatedSubmissions > submissionLimit) {
      _showSnack(
        'This run needs about $estimatedSubmissions submissions, above the $submissionLimit-submission limit. Select fewer profiles.',
      );
      return;
    }
    if (kIsWeb &&
        !await _confirmWebRun(estimatedSubmissions, submissionLimit)) {
      return;
    }

    ref.read(runResultsProvider.notifier).clear();
    ref.read(bruteForceResultStateProvider.notifier).setResult(null);
    ref.read(isRunningProvider.notifier).setRunning(true);
    ref.read(executionStatusProvider.notifier).setStatus('Compiling...');

    try {
      if (kIsWeb) {
        final payload = _buildWebRunPayload(
          code: code,
          bruteCode: bruteEnabled ? bruteCode : '',
          constraints: constraints,
          profiles: runProfiles,
          scales: eligibleScales,
          timeLimitSeconds: timeLimitSec,
          bruteCasesCount: bruteCasesCount,
        );
        await _runWeb(payload);
      } else {
        final output = await NativeRunBridge().run(
          code: code,
          constraints: constraints,
          categories: activeCategories,
          selectedProfiles: selectedProfiles,
          timeLimitSeconds: timeLimitSec,
          bruteEnabled: bruteEnabled,
          bruteCode: bruteCode,
          onStatus: (status) =>
              ref.read(executionStatusProvider.notifier).setStatus(status),
        );
        ref.read(runResultsProvider.notifier).setResults(output.profiles);
        ref
            .read(bruteForceResultStateProvider.notifier)
            .setResult(output.bruteForceResult);
        ref.read(executionStatusProvider.notifier).setStatus('Done');
      }
    } on Exception catch (e) {
      ref.read(executionStatusProvider.notifier).setStatus('Error: $e');
      final isCompileFailure =
          e.toString().contains('Compilation Error') ||
          e.toString().contains('Compilation timed out');
      if (isCompileFailure && ref.read(runResultsProvider).isEmpty) {
        ref
            .read(runResultsProvider.notifier)
            .addResult(
              ProfileResult(
                profileName: 'Compilation',
                description: 'Failed to compile solution.',
                scaleResults: [
                  ScaleResult(
                    n: 0,
                    timeMs: 0,
                    verdict: Verdict.compilationError,
                    errorMsg: e.toString(),
                  ),
                ],
                worstVerdict: Verdict.compilationError,
              ),
            );
      }
    } finally {
      ref.read(isRunningProvider.notifier).setRunning(false);
    }
  }

  Map<String, dynamic> _buildWebRunPayload({
    required String code,
    required String bruteCode,
    required Map<String, VariableInfo> constraints,
    required List<
      ({
        String category,
        AdversarialGenerator generator,
        AdversarialProfile profile,
      })
    >
    profiles,
    required List<int> scales,
    required double timeLimitSeconds,
    required int bruteCasesCount,
  }) {
    final casesByProfile = <Map<String, dynamic>>[];
    for (final item in profiles) {
      final cases = <Map<String, dynamic>>[];
      for (final n in scales) {
        final local = Map<String, VariableInfo>.from(constraints)
          ..['n'] = VariableInfo(name: 'n', minVal: 1, maxVal: n);
        cases.add({
          'n': n,
          'input': item.generator.generate(item.profile, local),
          'repeats': 3,
        });
      }
      casesByProfile.add({
        'name': '${item.category}: ${item.profile.name}',
        'description': item.profile.description,
        'cases': cases,
      });
    }

    final bruteCases = <Map<String, dynamic>>[];
    if (bruteCode.trim().isNotEmpty && profiles.isNotEmpty) {
      final item = profiles.first;
      for (var i = 1; i <= bruteCasesCount; i++) {
        final n = i;
        final local = Map<String, VariableInfo>.from(constraints)
          ..['n'] = VariableInfo(name: 'n', minVal: 1, maxVal: n);
        local['t'] = VariableInfo(
          name: 't',
          minVal: 1,
          maxVal: i,
          isTestCaseCount: true,
        );
        bruteCases.add({
          'n': n,
          'input': item.generator.generate(item.profile, local),
        });
      }
    }
    return {
      'solutionCode': code,
      if (bruteCode.trim().isNotEmpty) 'bruteCode': bruteCode,
      'profiles': casesByProfile,
      if (bruteCases.isNotEmpty) 'bruteCases': bruteCases,
      'timeLimitSeconds': timeLimitSeconds,
    };
  }

  Future<void> _runWeb(Map<String, dynamic> payload) async {
    final api = WebRunApi();
    ref
        .read(executionStatusProvider.notifier)
        .setStatus('Submitting run to secure C++ runner…');
    final started = await api.startRun(payload);
    final id = started['id'] as String;
    while (mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final run = await api.getRun(id);
      final status = run['status'] as String? ?? 'unknown';
      final progress = run['progress'] ?? 0;
      final total = run['total'] ?? 0;
      ref
          .read(executionStatusProvider.notifier)
          .setStatus('Runner $status: $progress/$total submissions');
      final rawResults = run['results'];
      if (rawResults is List) {
        ref
            .read(runResultsProvider.notifier)
            .setResults(
              rawResults
                  .cast<Map>()
                  .map<ProfileResult>(_profileResultFromJson)
                  .toList(),
            );
      }
      if (run['bruteForceResult'] is Map) {
        final brute = _bruteForceResultFromJson(
          (run['bruteForceResult'] as Map).cast<String, dynamic>(),
        );
        ref.read(bruteForceResultStateProvider.notifier).setResult(brute);
      }
      if (status == 'completed') {
        ref.read(executionStatusProvider.notifier).setStatus('Done');
        return;
      }
      if (status == 'failed') throw Exception(run['error'] ?? 'Runner failed.');
    }
  }

  ProfileResult _profileResultFromJson(Map raw) {
    final value = raw.cast<String, dynamic>();
    final scales = (value['scaleResults'] as List).map((item) {
      final scale = (item as Map).cast<String, dynamic>();
      return ScaleResult(
        n: scale['n'] as int,
        timeMs: scale['timeMs'] as int? ?? 0,
        verdict: _verdictFromString(scale['verdict'] as String? ?? 'crash'),
        errorMsg: scale['errorMsg'] as String?,
        breakingInput: scale['breakingInput'] as String?,
        memoryKb: scale['memoryKb'] as int?,
        inputTruncated: scale['breakingInputTruncated'] as bool? ?? false,
      );
    }).toList();
    return ProfileResult(
      profileName: value['profileName'] as String,
      description: value['description'] as String? ?? '',
      scaleResults: scales,
      worstVerdict: _verdictFromString(
        value['worstVerdict'] as String? ?? 'crash',
      ),
    );
  }

  BruteForceResult _bruteForceResultFromJson(Map<String, dynamic> value) {
    final mismatches = (value['mismatches'] as List? ?? const []).map((item) {
      final mismatch = (item as Map).cast<String, dynamic>();
      return Mismatch(
        input: mismatch['input'] as String? ?? '',
        outputA: mismatch['outputA'] as String? ?? '',
        outputB: mismatch['outputB'] as String? ?? '',
        roundNumber: mismatch['roundNumber'] as int? ?? 0,
      );
    }).toList();
    return BruteForceResult(
      mismatches: mismatches,
      roundsCompleted: value['roundsCompleted'] as int? ?? 0,
      verdict: _verdictFromString(value['verdict'] as String? ?? 'safe'),
      errorMessage: value['errorMessage'] as String?,
    );
  }

  Verdict _verdictFromString(String value) => Verdict.values.firstWhere(
    (item) => item.name == value,
    orElse: () => Verdict.crash,
  );

  Future<bool> _confirmWebRun(int estimated, int submissionLimit) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Run C++ tests on the web?'),
          content: Text(
            '$estimated Judge0 submissions are estimated for this run (maximum $submissionLimit). Your C++ code and generated inputs are sent to the execution provider.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Run tests'),
            ),
          ],
        ),
      ) ??
      false;

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final selectedCategories = ref.watch(selectedCategoriesProvider);
    final selectedProfiles = ref.watch(selectedProfilesProvider);
    final currentCode = ref.watch(codeInputProvider);
    final profileCategories = {
      ...selectedCategories,
      ...CategorySelector.autoSelectCategories(currentCode),
    };
    final isRunning = ref.watch(isRunningProvider);
    final bruteEnabled = ref.watch(bruteForceEnabledProvider);
    final timeLimitSec = ref.watch(timeLimitProvider);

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
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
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
                color: Colors.white70,
              ),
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
                color: Colors.white70,
              ),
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
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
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
                      color: isSelected
                          ? const Color(0xFF6C8EBF)
                          : Colors.white70,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  );
                }).toList(),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Profiles (no selection runs all)',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
                TextButton(
                  onPressed: selectedProfiles.isEmpty
                      ? null
                      : () =>
                            ref.read(selectedProfilesProvider.notifier).clear(),
                  child: const Text('All'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 76,
            child: profileCategories.isEmpty
                ? const Center(
                    child: Text(
                      'Choose a category or enter code to infer profiles.',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: profileCategories.expand<Widget>((
                        String category,
                      ) {
                        final generator = _generatorRegistry[category];
                        if (generator == null) return <Widget>[];
                        return generator.profiles.map<Widget>((profile) {
                          final key = '$category::${profile.name}';
                          final selected = selectedProfiles.contains(key);
                          return FilterChip(
                            label: Text(
                              profile.name,
                              style: const TextStyle(fontSize: 10),
                            ),
                            selected: selected,
                            onSelected: (_) => ref
                                .read(selectedProfilesProvider.notifier)
                                .toggleProfile(key),
                            visualDensity: VisualDensity.compact,
                          );
                        });
                      }).toList(),
                    ),
                  ),
          ),

          // Options row: time limit + brute toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                // Time limit
                const Text(
                  'TL:',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(width: 2),
                DropdownButton<double>(
                  value: timeLimitSec,
                  dropdownColor: const Color(0xFF2A2A2A),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  underline: const SizedBox(),
                  items:
                      List.generate(50, (i) => (i + 1) * 0.1) // 0.1 to 5.0
                          .map(
                            (s) => DropdownMenuItem(
                              value: double.parse(s.toStringAsFixed(1)),
                              child: Text('${s.toStringAsFixed(1)}s'),
                            ),
                          )
                          .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(timeLimitProvider.notifier).setLimit(val);
                    }
                  },
                ),
                const SizedBox(width: 8),
                // Brute force toggle
                const Text(
                  'Brute Force:',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                Switch(
                  value: bruteEnabled,
                  onChanged: (_) {
                    ref.read(bruteForceEnabledProvider.notifier).toggle();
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
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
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
