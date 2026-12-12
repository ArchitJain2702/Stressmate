import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/providers/app_state.dart';
import '../core/models/brute_force_result.dart';

class DiagnosticsPanel extends ConsumerStatefulWidget {
  const DiagnosticsPanel({super.key});

  @override
  ConsumerState<DiagnosticsPanel> createState() => _DiagnosticsPanelState();
}

class _DiagnosticsPanelState extends ConsumerState<DiagnosticsPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1E1E1E),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tab bar header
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
                Tab(text: 'Static Scan'),
                Tab(text: 'Complexity'),
                Tab(text: 'Brute Force'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _StaticScanTab(),
                _ComplexityTab(),
                _BruteForceTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: Static Scan findings (existing)
// ---------------------------------------------------------------------------

class _StaticScanTab extends ConsumerWidget {
  const _StaticScanTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final findings = ref.watch(scanFindingsProvider);

    if (findings.isEmpty) {
      return const Center(
        child: Text(
          'No issues found — or no code entered yet.',
          style: TextStyle(color: Colors.white38),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: findings.length,
      itemBuilder: (context, index) {
        final f = findings[index];
        final isHigh = f.severity == 'HIGH';
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isHigh
                ? Colors.red.shade900.withOpacity(0.3)
                : Colors.orange.shade900.withOpacity(0.3),
            border: Border.all(
              color: isHigh
                  ? Colors.red.shade700.withOpacity(0.6)
                  : Colors.orange.shade700.withOpacity(0.6),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isHigh ? Icons.error_outline : Icons.warning_amber_outlined,
                    color: isHigh
                        ? Colors.red.shade300
                        : Colors.orange.shade300,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${f.ruleId} — ${f.patternName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isHigh
                          ? Colors.red.withOpacity(0.2)
                          : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      f.severity,
                      style: TextStyle(
                        color: isHigh
                            ? Colors.red.shade300
                            : Colors.orange.shade300,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                f.whyItSlow,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '💡 ${f.fix}',
                style: TextStyle(
                  color: Colors.green.shade300,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: Complexity Chart
// ---------------------------------------------------------------------------

class _ComplexityTab extends ConsumerWidget {
  const _ComplexityTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(runResultsProvider);
    final fitResult = ref.watch(computedComplexityProvider);

    if (results.isEmpty) {
      return const Center(
        child: Text(
          'Run a stress test to see complexity analysis.',
          style: TextStyle(color: Colors.white38),
        ),
      );
    }

    if (fitResult == null) {
      return const Center(
        child: Text(
          'Not enough data points for complexity fitting.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    // Collect safe (n, timeMs) pairs for chart
    final Map<int, List<int>> byN = {};
    for (final profile in results) {
      for (final scale in profile.scaleResults) {
        if (scale.verdict.name == 'safe') {
          byN.putIfAbsent(scale.n, () => []).add(scale.timeMs);
        }
      }
    }

    final sortedNs = byN.keys.toList()..sort();
    if (sortedNs.isEmpty) {
      return const Center(
        child: Text(
          'No SAFE data points to plot.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final spots = sortedNs.map((n) {
      final list = byN[n]!..sort();
      final median = list[list.length ~/ 2].toDouble();
      return FlSpot(n.toDouble(), median);
    }).toList();

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final maxX = spots.last.x;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Complexity label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: fitResult.isClear
                  ? const Color(0xFF4CAF50).withOpacity(0.15)
                  : const Color(0xFFFFC107).withOpacity(0.15),
              border: Border.all(
                color: fitResult.isClear
                    ? const Color(0xFF4CAF50).withOpacity(0.5)
                    : const Color(0xFFFFC107).withOpacity(0.5),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.functions,
                  color: fitResult.isClear
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFFFC107),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Detected: ${fitResult.complexityClass.label}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'R²=${fitResult.r2.toStringAsFixed(3)}',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fitResult.complexityClass.description,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 16),

          // Line chart
          Expanded(
            child: LineChart(
              LineChartData(
                backgroundColor: const Color(0xFF1A1A1A),
                gridData: FlGridData(
                  show: true,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: Colors.white12, strokeWidth: 1),
                  getDrawingVerticalLine: (_) =>
                      FlLine(color: Colors.white12, strokeWidth: 1),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.white12),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    axisNameWidget: const Text(
                      'Time (ms)',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    axisNameWidget: const Text(
                      'n',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) => Text(
                        _formatN(value.toInt()),
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                minX: 0,
                maxX: maxX,
                minY: 0,
                maxY: maxY * 1.15,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: const Color(0xFF6C8EBF),
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, __, ___, ____) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: const Color(0xFF6C8EBF),
                            strokeWidth: 1.5,
                            strokeColor: Colors.white,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF6C8EBF).withOpacity(0.10),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatN(int n) {
    if (n >= 1000000) return '${n ~/ 1000000}M';
    if (n >= 1000) return '${n ~/ 1000}K';
    return '$n';
  }
}

// ---------------------------------------------------------------------------
// Tab 3: Brute Force Diff
// ---------------------------------------------------------------------------

class _BruteForceTab extends ConsumerWidget {
  const _BruteForceTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bfEnabled = ref.watch(bruteForceEnabledProvider);
    final bfResult = ref.watch(bruteForceResultStateProvider);
    final isRunning = ref.watch(isRunningProvider);

    if (!bfEnabled) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Enable brute force comparison in the editor panel to use this feature.',
            style: TextStyle(color: Colors.white38),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (isRunning && bfResult == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Running brute force comparison...',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    if (bfResult == null) {
      return const Center(
        child: Text(
          'Brute force comparison has not run yet.',
          style: TextStyle(color: Colors.white38),
        ),
      );
    }

    if (bfResult.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Comparison incomplete after ${bfResult.roundsCompleted} round(s): ${bfResult.errorMessage}',
            style: const TextStyle(color: Colors.orangeAccent),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (!bfResult.hasMismatches) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF4CAF50),
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              'No mismatches in ${bfResult.roundsCompleted} rounds!',
              style: const TextStyle(
                color: Color(0xFF4CAF50),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Outputs match for all test cases.',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFF9800).withOpacity(0.1),
            border: Border.all(color: const Color(0xFFFF9800).withOpacity(0.5)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '⚠️  ${bfResult.mismatches.length} mismatch(es) found in ${bfResult.roundsCompleted} rounds',
            style: const TextStyle(
              color: Color(0xFFFF9800),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        for (final mismatch in bfResult.mismatches)
          _MismatchCard(mismatch: mismatch),
      ],
    );
  }
}

class _MismatchCard extends StatefulWidget {
  const _MismatchCard({required this.mismatch});
  final Mismatch mismatch;

  @override
  State<_MismatchCard> createState() => _MismatchCardState();
}

class _MismatchCardState extends State<_MismatchCard> {
  bool _showInput = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.mismatch;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1A00),
        border: Border.all(color: const Color(0xFFFF9800).withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                const Icon(
                  Icons.bug_report_outlined,
                  color: Color(0xFFFF9800),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Round #${m.roundNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _showInput = !_showInput),
                  child: Text(
                    _showInput ? 'Hide Input' : 'Show Input',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          if (_showInput)
            _CodeBlock(label: 'Input', code: m.input, color: Colors.white70),
          _CodeBlock(
            label: 'Optimized Output',
            code: m.outputA,
            color: const Color(0xFFF44336),
          ),
          _CodeBlock(
            label: 'Brute Output',
            code: m.outputB,
            color: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({
    required this.label,
    required this.code,
    required this.color,
  });
  final String label;
  final String code;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF121212),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              code.trim().length > 500
                  ? '${code.trim().substring(0, 500)}…'
                  : code.trim(),
              style: GoogleFonts.jetBrainsMono(
                fontSize: 11,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
