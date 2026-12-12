import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class ArraysGenerator extends AdversarialGenerator {
  ArraysGenerator()
    : super(
        categoryName: 'Arrays',
        profiles: [
          AdversarialProfile(
            name: 'Sorted Ascending',
            description: 'KILLS: Quicksort with first/last pivot.',
          ),
          AdversarialProfile(
            name: 'Sorted Descending',
            description: 'KILLS: Insertion sort worst case.',
          ),
          AdversarialProfile(
            name: 'All Identical',
            description: 'KILLS: Quicksort without 3-way partition.',
          ),
          AdversarialProfile(
            name: 'All Maximum Values',
            description: 'KILLS: Integer overflow in sum.',
          ),
          AdversarialProfile(
            name: 'All Minimum Values',
            description: 'KILLS: Off-by-one at lower boundary.',
          ),
          AdversarialProfile(
            name: 'Alternating Min-Max',
            description: 'KILLS: Median-of-3 pivot implementations.',
          ),
          AdversarialProfile(
            name: 'Organ Pipe',
            description: 'KILLS: Introsort / naive median-of-3 quicksort.',
          ),
          AdversarialProfile(
            name: 'Introsort Killer',
            description:
                'KILLS: std::sort (C++ introsort) forces near-worst-case.',
          ),
          AdversarialProfile(
            name: 'Random Permutation',
            description: 'BASELINE: Should be fastest profile.',
          ),
          AdversarialProfile(
            name: 'Nearly Sorted',
            description: 'TESTS: Adaptive sort advantage.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    final n = constraints['n']?.maxVal ?? 100000;

    switch (profile.name) {
      case 'Sorted Ascending':
        return '$n\n${List.generate(n, (i) => i + 1).join(' ')}\n';

      case 'Sorted Descending':
        return '$n\n${List.generate(n, (i) => n - i).join(' ')}\n';

      case 'All Identical':
        int k = constraints['a']?.maxVal ?? 1000000000;
        return '$n\n${List.generate(n, (_) => k).join(' ')}\n';

      case 'All Maximum Values':
        int hi = constraints['a']?.maxVal ?? 1000000000;
        return '$n\n${List.generate(n, (_) => hi).join(' ')}\n';

      case 'All Minimum Values':
        int lo = constraints['a']?.minVal ?? 1;
        return '$n\n${List.generate(n, (_) => lo).join(' ')}\n';

      case 'Alternating Min-Max':
        int alo = 1;
        int ahi = constraints['a']?.maxVal ?? 1000000000;
        return '$n\n${List.generate(n, (i) => i % 2 == 0 ? alo : ahi).join(' ')}\n';

      case 'Organ Pipe':
        int half = n ~/ 2;
        return '$n\n${[...List.generate(half, (i) => i + 1), ...List.generate(n - half, (i) => half - i)].join(' ')}\n';

      case 'Introsort Killer':
        // Simplified introsort killer for generating permutations
        // Uses Musser's anti-quicksort sequence logic approximation
        List<int> a = List.generate(n, (i) => i + 1);
        int gas = n - 1;
        for (int i = 0; i < n ~/ 2; i++) {
          int temp = a[i];
          a[i] = a[gas];
          a[gas] = temp;
          gas--;
        }
        return '$n\n${a.join(' ')}\n';

      case 'Random Permutation':
        List<int> a2 = List.generate(n, (i) => i + 1);
        Random rng = Random(42);
        for (int i = n - 1; i > 0; i--) {
          int j = rng.nextInt(i + 1);
          int t = a2[i];
          a2[i] = a2[j];
          a2[j] = t;
        }
        return '$n\n${a2.join(' ')}\n';

      case 'Nearly Sorted':
        List<int> a3 = List.generate(n, (i) => i + 1);
        int swaps = sqrt(n).floor();
        Random rng2 = Random(42);
        for (int i = 0; i < swaps; i++) {
          int p = rng2.nextInt(n);
          int q = rng2.nextInt(n);
          int t = a3[p];
          a3[p] = a3[q];
          a3[q] = t;
        }
        return '$n\n${a3.join(' ')}\n';

      default:
        return '$n\n${List.generate(n, (i) => i + 1).join(' ')}\n';
    }
  }
}
