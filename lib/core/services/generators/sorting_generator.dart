import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class SortingGenerator extends AdversarialGenerator {
  SortingGenerator()
    : super(
        categoryName: 'Sorting',
        profiles: [
          AdversarialProfile(
            name: 'Already Sorted',
            description:
                'Insertion sort best case O(n). Naive quicksort first/last pivot worst.',
          ),
          AdversarialProfile(
            name: 'Reverse Sorted',
            description: 'Insertion sort worst case O(n^2). Bubble sort worst.',
          ),
          AdversarialProfile(
            name: 'All Duplicates',
            description:
                '3-way partition needed. Without it: quicksort O(n^2).',
          ),
          AdversarialProfile(
            name: 'Organ Pipe',
            description:
                'Classic introsort adversarial. Median-of-3 worst case.',
          ),
          AdversarialProfile(
            name: 'Many Repeats Small Range',
            description:
                'Counting sort optimal. Tests counting sort awareness.',
          ),
          AdversarialProfile(
            name: 'Large Values Small Range',
            description:
                'Naive counting sort fails. Coordinate compression needed.',
          ),
          AdversarialProfile(
            name: 'Nearly Sorted sqrt(n) swaps',
            description:
                'Adaptive sorts fast here. Non-adaptive same O(n log n).',
          ),
          AdversarialProfile(
            name: 'Maximum Inversions Alternating',
            description: 'Maximum inversions ~n^2/4. Tests inversion count.',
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
      case 'Already Sorted':
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
        break;

      case 'Reverse Sorted':
        buffer.writeln(List.generate(n, (i) => n - i).join(' '));
        break;

      case 'All Duplicates':
        buffer.writeln(List.generate(n, (_) => n ~/ 2).join(' '));
        break;

      case 'Organ Pipe':
        int h = n ~/ 2;
        buffer.writeln(
          [
            ...List.generate(h, (i) => i + 1),
            ...List.generate(n - h, (i) => h - i),
          ].join(' '),
        );
        break;

      case 'Many Repeats Small Range':
        final rng = Random(42);
        int maxVal = max(1, sqrt(n).floor());
        buffer.writeln(
          List.generate(n, (_) => rng.nextInt(maxVal) + 1).join(' '),
        );
        break;

      case 'Large Values Small Range':
        final rng = Random(42);
        int base = 1000000000 - 100;
        buffer.writeln(
          List.generate(n, (_) => base + rng.nextInt(101)).join(' '),
        );
        break;

      case 'Nearly Sorted sqrt(n) swaps':
        List<int> a = List.generate(n, (i) => i + 1);
        int swaps = sqrt(n).floor();
        final rng = Random(42);
        for (int i = 0; i < swaps; i++) {
          int p = rng.nextInt(n);
          int q = rng.nextInt(n);
          int t = a[p];
          a[p] = a[q];
          a[q] = t;
        }
        buffer.writeln(a.join(' '));
        break;

      case 'Maximum Inversions Alternating':
        List<int> a = [];
        int left = 1;
        int right = n;
        for (int i = 0; i < n; i++) {
          if (i % 2 == 0) {
            a.add(right--);
          } else {
            a.add(left++);
          }
        }
        buffer.writeln(a.join(' '));
        break;

      default:
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
    }

    return buffer.toString();
  }
}
