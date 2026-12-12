import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/editor_panel.dart';
import '../widgets/results_panel.dart';
import '../widgets/diagnostics_panel.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.speed, color: Color(0xFF6C8EBF)),
            const SizedBox(width: 12),
            const Text(
              'StressMate',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF6C8EBF).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.bolt, size: 16, color: Color(0xFF6C8EBF)),
                SizedBox(width: 4),
                Text(
                  'v1.0.0',
                  style: TextStyle(
                    color: Color(0xFF6C8EBF),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 900) {
            return DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Editor'),
                      Tab(text: 'Results'),
                      Tab(text: 'Diagnostics'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        const EditorPanel(),
                        const ResultsPanel(),
                        const DiagnosticsPanel(),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return Row(
            children: [
              const Expanded(
                flex: 4,
                child: EditorPanel(),
              ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.02),
              const VerticalDivider(width: 1, color: Colors.white12),
              Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        const Expanded(flex: 1, child: ResultsPanel()),
                        const Divider(height: 1, color: Colors.white12),
                        const Expanded(flex: 1, child: DiagnosticsPanel()),
                      ],
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 500.ms, delay: 200.ms)
                  .slideX(begin: 0.02),
            ],
          );
        },
      ),
    );
  }
}
