import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class BinarySearchGenerator extends AdversarialGenerator {
  BinarySearchGenerator()
    : super(
        categoryName: 'Binary Search',
        profiles: [
          AdversarialProfile(
            name: 'Target at Left Boundary',
            description: 'Loop condition lo <= hi vs lo < hi.',
          ),
          AdversarialProfile(
            name: 'Target at Right Boundary',
            description: 'Most common off-by-one from right side.',
          ),
          AdversarialProfile(
            name: 'Target Not Present',
            description:
                'lower_bound returns index 0. Custom BS must return "not found".',
          ),
          AdversarialProfile(
            name: 'All Elements Equal',
            description: 'lower_bound=0, upper_bound=n.',
          ),
          AdversarialProfile(
            name: 'Binary Search on Answer',
            description: 'O(n log(max_pos)) total.',
          ),
          AdversarialProfile(
            name: 'Rotated Sorted Array',
            description:
                'Standard BS fails. Modified BS check which half is sorted.',
          ),
          AdversarialProfile(
            name: 'Duplicates Find Leftmost+Rightmost',
            description: 'lower_bound gives first, upper_bound-1 gives last.',
          ),
          AdversarialProfile(
            name: 'Float Binary Search (sqrt)',
            description:
                'Integer mid loses precision. double mid=(lo+hi)/2.0 required.',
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
      case 'Target at Left Boundary':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
        buffer.writeln('1');
        break;

      case 'Target at Right Boundary':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
        buffer.writeln('$n');
        break;

      case 'Target Not Present':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => (i + 1) * 2).join(' '));
        buffer.writeln('1'); // Less than all
        break;

      case 'All Elements Equal':
        buffer.writeln('$n');
        buffer.writeln(List.filled(n, 5).join(' '));
        buffer.writeln('5');
        break;

      case 'Binary Search on Answer':
        buffer.writeln('$n');
        int current = 1;
        List<int> pos = [];
        final rng = Random(42);
        for (int i = 0; i < n; i++) {
          pos.add(current);
          current += rng.nextInt(100) + 1;
        }
        buffer.writeln(pos.join(' '));
        buffer.writeln('${max(2, n ~/ 10)}'); // k cows
        break;

      case 'Rotated Sorted Array':
        buffer.writeln('$n');
        List<int> a = [];
        for (int i = n ~/ 2 + 1; i <= n; i++) a.add(i);
        for (int i = 1; i <= n ~/ 2; i++) a.add(i);
        buffer.writeln(a.join(' '));
        buffer.writeln('1');
        break;

      case 'Duplicates Find Leftmost+Rightmost':
        buffer.writeln('$n');
        int q1 = n ~/ 4;
        int q2 = n ~/ 2;
        int q3 = n - q1 - q2;
        List<int> a2 = [];
        a2.addAll(List.filled(q1, 1));
        a2.addAll(List.filled(q2, 5));
        a2.addAll(List.filled(q3, 9));
        buffer.writeln(a2.join(' '));
        buffer.writeln('5');
        break;

      case 'Float Binary Search (sqrt)':
        int val = constraints['n']?.maxVal ?? 1000000000;
        buffer.writeln('$val');
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
