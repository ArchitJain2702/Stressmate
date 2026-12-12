import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/providers/app_state.dart';
import '../core/models/scale_result.dart';
import '../core/services/verdict_system.dart';

class ResultsPanel extends ConsumerWidget {
  const ResultsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRunning = ref.watch(isRunningProvider);
    final results = ref.watch(runResultsProvider);
    final verdict = ref.watch(computedVerdictProvider);
    final status = ref.watch(executionStatusProvider);

    return Container(
      color: const Color(0xFF252525),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header row
          Row(
            children: [
              const Text(
                'Results & Scaling',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (isRunning)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (results.isNotEmpty)
                _VerdictBadge(verdict: verdict),
            ],
          ),
          const SizedBox(height: 8),
          if (status != 'Idle')
            Text(
              status,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          const SizedBox(height: 8),

          // Body
          Expanded(
            child: results.isEmpty && !isRunning
                ? const Center(
                    child: Text(
                      'Run a stress test to see results.',
                      style: TextStyle(color: Colors.white38),
                    ),
                  )
                : ListView(
                    children: [
                      // Verdict detail card
                      if (results.isNotEmpty) ...[
                        _VerdictDetailCard(verdict: verdict),
                        const SizedBox(height: 12),
                      ],
                      // Profile results
                      for (final profile in results)
                        _ProfileResultCard(profile: profile),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verdict badge
// ---------------------------------------------------------------------------

class _VerdictBadge extends StatelessWidget {
  const _VerdictBadge({required this.verdict});

  final VerdictDetails verdict;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _verdictColor(verdict.verdict).withOpacity(0.2),
        border: Border.all(color: _verdictColor(verdict.verdict)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        verdict.verdict.label,
        style: TextStyle(
          color: _verdictColor(verdict.verdict),
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verdict detail card
// ---------------------------------------------------------------------------

class _VerdictDetailCard extends StatelessWidget {
  const _VerdictDetailCard({required this.verdict});

  final VerdictDetails verdict;

  @override
  Widget build(BuildContext context) {
    final color = _verdictColor(verdict.verdict);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_verdictIcon(verdict.verdict), color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                verdict.verdict.label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            verdict.explanation,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          if (verdict.totalProfiles > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _StatChip('✅ Safe', verdict.safeCount, Colors.green),
                if (verdict.riskyCount > 0)
                  _StatChip('⚠️ Risky', verdict.riskyCount, Colors.amber),
                if (verdict.tleCount > 0)
                  _StatChip('🔴 TLE', verdict.tleCount, Colors.red),
                if (verdict.crashCount > 0)
                  _StatChip(
                    '💀 Crash',
                    verdict.crashCount,
                    Colors.red.shade900,
                  ),
                if (verdict.memoryLimitCount > 0)
                  _StatChip(
                    '🧠 MLE',
                    verdict.memoryLimitCount,
                    Colors.deepOrange,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Profile result card with scaling table
// ---------------------------------------------------------------------------

class _ProfileResultCard extends StatefulWidget {
  const _ProfileResultCard({required this.profile});
  final ProfileResult profile;

  @override
  State<_ProfileResultCard> createState() => _ProfileResultCardState();
}

class _ProfileResultCardState extends State<_ProfileResultCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final worstColor = _scaleVerdictColor(profile.worstVerdict);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: worstColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // Header row (always visible)
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: worstColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      profile.profileName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    profile.worstVerdict.name.toUpperCase(),
                    style: TextStyle(color: worstColor, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Colors.white38,
                  ),
                ],
              ),
            ),
          ),
          // Expanded scaling table
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    profile.description,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  _ScalingTable(results: profile.scaleResults),
                  for (final failure in profile.scaleResults.where(
                    (r) => r.errorMsg != null,
                  )) ...[
                    const SizedBox(height: 8),
                    Text(
                      failure.errorMsg!,
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 12,
                      ),
                    ),
                    if (failure.breakingInput != null)
                      SelectableText(
                        'Input${failure.inputTruncated ? ' preview (truncated)' : ''}:\n${failure.breakingInput}',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          color: Colors.white54,
                        ),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ScalingTable extends StatelessWidget {
  const _ScalingTable({required this.results});
  final List<ScaleResult> results;

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2),
      },
      children: [
        // Header
        TableRow(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white12)),
          ),
          children: ['n', 'Time (ms)', 'Verdict']
              .map(
                (h) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    h,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              )
              .toList(),
        ),
        // Data rows
        for (final r in results)
          TableRow(
            children: [
              _cell(_formatN(r.n)),
              _cell('${r.timeMs}'),
              _cell(
                r.verdict.name.toUpperCase(),
                color: _scaleVerdictColor(r.verdict),
              ),
            ],
          ),
      ],
    );
  }

  Widget _cell(String text, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Text(
      text,
      style: GoogleFonts.jetBrainsMono(
        fontSize: 12,
        color: color ?? Colors.white70,
      ),
    ),
  );

  String _formatN(int n) {
    if (n >= 1000000) return '${n ~/ 1000000}M';
    if (n >= 1000) return '${n ~/ 1000}K';
    return '$n';
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Color _verdictColor(OverallVerdict v) {
  switch (v) {
    case OverallVerdict.safe:
      return const Color(0xFF4CAF50);
    case OverallVerdict.risky:
      return const Color(0xFFFFC107);
    case OverallVerdict.tle:
      return const Color(0xFFF44336);
    case OverallVerdict.crash:
    case OverallVerdict.memoryLimit:
      return const Color(0xFF880E4F);
    case OverallVerdict.bug:
      return const Color(0xFFFF9800);
    case OverallVerdict.bugAndTle:
      return const Color(0xFF9C27B0);
    case OverallVerdict.compilationError:
      return const Color(0xFF607D8B);
    case OverallVerdict.pending:
      return const Color(0xFF9E9E9E);
  }
}

Color _scaleVerdictColor(Verdict v) {
  switch (v) {
    case Verdict.safe:
      return const Color(0xFF4CAF50);
    case Verdict.risky:
      return const Color(0xFFFFC107);
    case Verdict.tle:
      return const Color(0xFFF44336);
    case Verdict.crash:
    case Verdict.memoryLimit:
      return const Color(0xFF880E4F);
    case Verdict.wrongAnswer:
      return const Color(0xFFFF9800);
    case Verdict.compilationError:
      return const Color(0xFF607D8B);
  }
}

IconData _verdictIcon(OverallVerdict v) {
  switch (v) {
    case OverallVerdict.safe:
      return Icons.check_circle_outline;
    case OverallVerdict.risky:
      return Icons.warning_amber_outlined;
    case OverallVerdict.tle:
      return Icons.timer_off_outlined;
    case OverallVerdict.crash:
      return Icons.dangerous_outlined;
    case OverallVerdict.memoryLimit:
      return Icons.memory;
    case OverallVerdict.bug:
      return Icons.bug_report_outlined;
    case OverallVerdict.bugAndTle:
      return Icons.error_outline;
    case OverallVerdict.compilationError:
      return Icons.code_off;
    case OverallVerdict.pending:
      return Icons.hourglass_empty;
  }
}
