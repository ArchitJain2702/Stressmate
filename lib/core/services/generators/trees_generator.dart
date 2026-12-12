import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class TreesGenerator extends AdversarialGenerator {
  TreesGenerator()
    : super(
        categoryName: 'Trees',
        profiles: [
          AdversarialProfile(
            name: 'Left-Skewed Chain',
            description: 'MOST CRITICAL TREE PROFILE. Stack overflow.',
          ),
          AdversarialProfile(
            name: 'Right-Skewed Chain',
            description: 'Catches left-first vs right-first DFS assumptions.',
          ),
          AdversarialProfile(
            name: 'Perfectly Balanced Binary Tree',
            description: 'SAFE BASELINE: Depth=17 for n=100000.',
          ),
          AdversarialProfile(
            name: 'Star Tree',
            description: 'Max degree at root=n-1.',
          ),
          AdversarialProfile(
            name: 'Caterpillar Tree',
            description: 'Real-world shape. DFS alternates spine and leaves.',
          ),
          AdversarialProfile(
            name: 'Random Tree (Prufer)',
            description: 'Average depth O(sqrt(n)). Tests average-case.',
          ),
          AdversarialProfile(
            name: 'Heavy Path Tree',
            description: 'HLD stress test.',
          ),
          AdversarialProfile(
            name: 'Complete Ternary Tree',
            description: 'Branching factor=3. Memory per node matters.',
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
    buffer.writeln('$n');

    switch (profile.name) {
      case 'Left-Skewed Chain':
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1}');
        }
        break;

      case 'Right-Skewed Chain':
        for (int i = n; i > 1; i--) {
          buffer.writeln('$i ${i - 1}');
        }
        break;

      case 'Perfectly Balanced Binary Tree':
        for (int i = 2; i <= n; i++) {
          buffer.writeln('$i ${i ~/ 2}');
        }
        break;

      case 'Star Tree':
        for (int i = 2; i <= n; i++) {
          buffer.writeln('1 $i');
        }
        break;

      case 'Caterpillar Tree':
        int half = n ~/ 2;
        // Spine
        for (int i = 1; i < half; i++) {
          buffer.writeln('$i ${i + 1}');
        }
        // Leaves attached to spine
        for (int i = 1; i <= half && (half + i) <= n; i++) {
          buffer.writeln('$i ${half + i}');
        }
        // Any remaining attached to node 1
        for (int i = half * 2 + 1; i <= n; i++) {
          buffer.writeln('1 $i');
        }
        break;

      case 'Random Tree (Prufer)':
        // Decode a random Prufer sequence
        if (n <= 2) {
          if (n == 2) buffer.writeln('1 2');
          break;
        }
        final rng = Random(42);
        final prufer = List.generate(n - 2, (_) => rng.nextInt(n) + 1);
        final degree = List.filled(n + 1, 1);
        for (int p in prufer) degree[p]++;

        int ptr = 1;
        while (degree[ptr] != 1) ptr++;
        int leaf = ptr;

        for (int p in prufer) {
          buffer.writeln('$leaf $p');
          degree[leaf]--;
          degree[p]--;
          if (p < ptr && degree[p] == 1) {
            leaf = p;
          } else {
            ptr++;
            while (ptr <= n && degree[ptr] != 1) ptr++;
            leaf = ptr;
          }
        }
        buffer.writeln('$leaf $n'); // The remaining edge
        break;

      case 'Heavy Path Tree':
        int spineLen = (n * 0.9).floor();
        for (int i = 1; i < spineLen; i++) {
          buffer.writeln('$i ${i + 1}');
        }
        for (int i = spineLen + 1; i <= n; i++) {
          buffer.writeln('1 $i');
        }
        break;

      case 'Complete Ternary Tree':
        for (int i = 1; i <= n; i++) {
          if (3 * i - 1 <= n) buffer.writeln('$i ${3 * i - 1}');
          if (3 * i <= n) buffer.writeln('$i ${3 * i}');
          if (3 * i + 1 <= n) buffer.writeln('$i ${3 * i + 1}');
        }
        break;

      default:
        for (int i = 1; i < n; i++) {
          buffer.writeln('$i ${i + 1}');
        }
    }

    return buffer.toString();
  }
}
