import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class GraphsUnweightedGenerator extends AdversarialGenerator {
  GraphsUnweightedGenerator()
    : super(
        categoryName: 'Graphs (Unweighted)',
        profiles: [
          AdversarialProfile(
            name: 'Path Chain',
            description: 'CRITICAL: Recursive DFS stack overflow.',
          ),
          AdversarialProfile(
            name: 'Complete Graph',
            description: 'KILLS: O(E) algorithms on dense graphs.',
          ),
          AdversarialProfile(
            name: 'Star Graph',
            description: 'KILLS: Degree-based algorithms.',
          ),
          AdversarialProfile(
            name: 'Bipartite Complete',
            description: 'KILLS: Bipartite detection bugs.',
          ),
          AdversarialProfile(
            name: 'Disconnected Components',
            description: 'KILLS: Single BFS/DFS (misses components).',
          ),
          AdversarialProfile(
            name: 'Cycle Graph',
            description: 'KILLS: Topological sort (must detect cycle).',
          ),
          AdversarialProfile(
            name: 'Dense Random',
            description: 'BASELINE: Average case.',
          ),
          AdversarialProfile(
            name: 'Binary Tree as Graph',
            description: 'SAFE PROFILE: DFS depth=log2(n).',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 100000;

    // We'll build the edges and then return them.
    final buffer = StringBuffer();

    switch (profile.name) {
      case 'Path Chain':
        int m = n - 1;
        buffer.writeln('$n $m');
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1}');
        }
        break;

      case 'Complete Graph':
        n = min(
          n,
          2000,
        ); // Cap n at 2000 to prevent massive memory/output limit
        int m = n * (n - 1) ~/ 2;
        buffer.writeln('$n $m');
        for (int i = 1; i <= n; i++) {
          for (int j = i + 1; j <= n; j++) {
            buffer.writeln('$i $j');
          }
        }
        break;

      case 'Star Graph':
        int m = n - 1;
        buffer.writeln('$n $m');
        for (int i = 2; i <= n; i++) {
          buffer.writeln('1 $i');
        }
        break;

      case 'Bipartite Complete':
        n = min(n, 1500); // Cap n to prevent massive output
        int half = n ~/ 2;
        int m = half * (n - half);
        buffer.writeln('$n $m');
        for (int i = 1; i <= half; i++) {
          for (int j = half + 1; j <= n; j++) {
            buffer.writeln('$i $j');
          }
        }
        break;

      case 'Disconnected Components':
        int k = max(2, sqrt(n).floor()); // Number of components
        int len = n ~/ k;
        int m = (len - 1) * k;
        buffer.writeln('$n $m');
        int current = 1;
        for (int i = 0; i < k; i++) {
          for (int j = 0; j < len - 1; j++) {
            buffer.writeln('$current ${current + 1}');
            current++;
          }
          current++; // Skip the link to next component
        }
        break;

      case 'Cycle Graph':
        int m = n;
        buffer.writeln('$n $m');
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1}');
        }
        buffer.writeln('$n 1');
        break;

      case 'Dense Random':
        n = min(n, 1500);
        final rng = Random(42);
        final edges = <String>[];
        for (int i = 1; i <= n; i++) {
          for (int j = i + 1; j <= n; j++) {
            if (rng.nextDouble() < 0.3) {
              edges.add('$i $j');
            }
          }
        }
        buffer.writeln('$n ${edges.length}');
        for (final e in edges) {
          buffer.writeln(e);
        }
        break;

      case 'Binary Tree as Graph':
        int m = n - 1;
        buffer.writeln('$n $m');
        for (int i = 1; i <= n ~/ 2; i++) {
          if (2 * i <= n) buffer.writeln('$i ${2 * i}');
          if (2 * i + 1 <= n) buffer.writeln('$i ${2 * i + 1}');
        }
        break;

      default:
        buffer.writeln('$n 0');
    }

    return buffer.toString();
  }
}
