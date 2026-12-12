import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class HeapsGenerator extends AdversarialGenerator {
  HeapsGenerator()
    : super(
        categoryName: 'Heaps',
        profiles: [
          AdversarialProfile(
            name: 'All Same Priority',
            description: 'Tests equal-priority handling and stability.',
          ),
          AdversarialProfile(
            name: 'Decreasing Insert (Max-Heap Best)',
            description: 'Each new element smaller than root: sift-up 0 steps.',
          ),
          AdversarialProfile(
            name: 'Increasing Insert (Max-Heap Worst)',
            description: 'O(log n) per insert. True O(n log n) worst case.',
          ),
          AdversarialProfile(
            name: 'Interleaved at Size n/2',
            description:
                'Simulates Dijkstra lazy deletion. O(log(n/2)) per operation.',
          ),
          AdversarialProfile(
            name: 'K Largest Elements',
            description:
                'Min-heap size k: O(n log k). Max-heap k pops: O(n log n).',
          ),
          AdversarialProfile(
            name: 'Heap Sort Validation',
            description: 'Correctness test.',
          ),
          AdversarialProfile(
            name: 'Comparator Overflow',
            description: 'return a-b comparator overflows.',
          ),
          AdversarialProfile(
            name: 'Dijkstra Lazy Deletion',
            description: 'PQ has O(3n) entries. Tests memory for O(E) entries.',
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
    final rng = Random(42);

    switch (profile.name) {
      case 'All Same Priority':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        for (int i = 0; i < ops; i++) buffer.writeln('PUSH 42');
        for (int i = 0; i < ops; i++) buffer.writeln('POP');
        break;

      case 'Decreasing Insert (Max-Heap Best)':
        buffer.writeln('$n');
        for (int i = n; i >= 1; i--) buffer.writeln('PUSH $i');
        break;

      case 'Increasing Insert (Max-Heap Worst)':
        buffer.writeln('$n');
        for (int i = 1; i <= n; i++) buffer.writeln('PUSH $i');
        break;

      case 'Interleaved at Size n/2':
        int half = n ~/ 2;
        int ops = half + half * 2;
        buffer.writeln('$ops');
        for (int i = 1; i <= half; i++)
          buffer.writeln('PUSH ${rng.nextInt(1000000)}');
        for (int i = 0; i < half; i++) {
          buffer.writeln('PUSH ${rng.nextInt(1000000)}');
          buffer.writeln('POP');
        }
        break;

      case 'K Largest Elements':
        int k = max(1, sqrt(n).floor());
        int ops = n + k;
        buffer.writeln('$ops');
        for (int i = 0; i < n; i++)
          buffer.writeln('PUSH ${rng.nextInt(1000000000)}');
        for (int i = 0; i < k; i++) buffer.writeln('POP');
        break;

      case 'Heap Sort Validation':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        for (int i = 0; i < ops; i++)
          buffer.writeln('PUSH ${rng.nextInt(1000000000)}');
        for (int i = 0; i < ops; i++) buffer.writeln('POP');
        break;

      case 'Comparator Overflow':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        for (int i = 0; i < ops; i++) {
          buffer.writeln(i % 2 == 0 ? 'PUSH 2147483647' : 'PUSH -2147483648');
        }
        for (int i = 0; i < ops; i++) buffer.writeln('POP');
        break;

      case 'Dijkstra Lazy Deletion':
        int nodes = min(n, 30000);
        int ops = nodes * 3 + nodes;
        buffer.writeln('$ops');
        for (int i = 1; i <= nodes; i++) {
          buffer.writeln('PUSH ${rng.nextInt(10000) + 10000}');
          buffer.writeln('PUSH ${rng.nextInt(10000) + 5000}');
          buffer.writeln('PUSH ${rng.nextInt(5000)}');
        }
        for (int i = 0; i < nodes; i++) buffer.writeln('POP');
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
