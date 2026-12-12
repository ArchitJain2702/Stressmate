import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class GraphsWeightedGenerator extends AdversarialGenerator {
  GraphsWeightedGenerator()
    : super(
        categoryName: 'Graphs (Weighted)',
        profiles: [
          AdversarialProfile(
            name: 'All Same Weight',
            description: 'Dijkstra overkill — BFS sufficient.',
          ),
          AdversarialProfile(
            name: 'Strictly Increasing Weights',
            description: 'Greedy correctness on monotone weights.',
          ),
          AdversarialProfile(
            name: 'Negative Edges No Cycle',
            description: 'KILLS DIJKSTRA: Wrong answer with negative edges.',
          ),
          AdversarialProfile(
            name: 'Negative Cycle Present',
            description: 'Tests negative cycle detection.',
          ),
          AdversarialProfile(
            name: 'Zero Weight Edges',
            description: '0-1 BFS optimal.',
          ),
          AdversarialProfile(
            name: 'Max Weight Overflow',
            description: 'KILLS: dist[u]+w overflows int.',
          ),
          AdversarialProfile(
            name: 'Prim MST Adversarial',
            description: 'Prim O(V^2) vs Prim+PQ O(E log V).',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 100000;
    final buffer = StringBuffer();

    switch (profile.name) {
      case 'All Same Weight':
        n = min(n, 50000);
        final rng = Random(42);
        final edges = <String>[];
        // Sparse random graph p=0.05
        int mTarget = (n * 1.5).toInt(); // Approximate sparse graph
        for (int i = 0; i < mTarget; i++) {
          int u = rng.nextInt(n) + 1;
          int v = rng.nextInt(n) + 1;
          if (u != v) {
            edges.add('$u $v 1');
          }
        }
        buffer.writeln('$n ${edges.length}');
        for (final e in edges) buffer.writeln(e);
        break;

      case 'Strictly Increasing Weights':
        int m = n - 1;
        buffer.writeln('$n $m');
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1} ${i + 1}');
        }
        break;

      case 'Negative Edges No Cycle':
        // DAG (edges only lower->higher index)
        int m = n - 1;
        buffer.writeln('$n $m');
        final rng = Random(42);
        for (int i = 1; i < n; i++) {
          if (rng.nextDouble() < 0.3) {
            int w = -(rng.nextInt(10) + 1);
            buffer.writeln('$i ${i + 1} $w');
          } else {
            buffer.writeln('$i ${i + 1} 1');
          }
        }
        break;

      case 'Negative Cycle Present':
        n = max(n, 3);
        int m = n;
        buffer.writeln('$n $m');
        // Cycle 1-2-3-1
        buffer.writeln('1 2 5');
        buffer.writeln('2 3 5');
        buffer.writeln('3 1 -15');
        // Path chain for the rest
        for (int i = 3; i < n; i++) {
          buffer.writeln('$i ${i + 1} 1');
        }
        break;

      case 'Zero Weight Edges':
        int m = n - 1;
        buffer.writeln('$n $m');
        final rng = Random(42);
        for (int i = 1; i < n; i++) {
          if (rng.nextDouble() < 0.5) {
            buffer.writeln('$i ${i + 1} 0');
          } else {
            int w = rng.nextInt(100) + 1;
            buffer.writeln('$i ${i + 1} $w');
          }
        }
        break;

      case 'Max Weight Overflow':
        int m = n - 1;
        buffer.writeln('$n $m');
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1} 1000000000');
        }
        break;

      case 'Prim MST Adversarial':
        n = min(n, 1500);
        final edges = <String>[];
        final rng = Random(42);
        for (int i = 1; i <= n; i++) {
          for (int j = i + 1; j <= n; j++) {
            if (rng.nextDouble() < 0.5) {
              int w = rng.nextInt(1000) + 1;
              edges.add('$i $j $w');
            }
          }
        }
        buffer.writeln('$n ${edges.length}');
        for (final e in edges) buffer.writeln(e);
        break;

      default:
        buffer.writeln('$n 0');
    }

    return buffer.toString();
  }
}
