import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class Dp1dGenerator extends AdversarialGenerator {
  Dp1dGenerator()
    : super(
        categoryName: 'DP (1D)',
        profiles: [
          AdversarialProfile(
            name: 'Strictly Increasing',
            description: 'LIS=n. O(n^2) naive TLEs.',
          ),
          AdversarialProfile(
            name: 'Strictly Decreasing',
            description: 'LIS=1.',
          ),
          AdversarialProfile(
            name: 'Alternating Up-Down',
            description: 'LIS=n/2. Non-trivial.',
          ),
          AdversarialProfile(
            name: 'All Equal',
            description: 'LIS strict=1, LIS non-strict=n.',
          ),
          AdversarialProfile(
            name: 'Knapsack Worst Case',
            description: 'O(n*capacity) MLE/TLE.',
          ),
          AdversarialProfile(
            name: 'Kadane All Negative',
            description: 'Must initialize max=a[0] not 0.',
          ),
          AdversarialProfile(
            name: 'Coin Change Large Target',
            description: 'Tests DP over value range vs item count.',
          ),
          AdversarialProfile(
            name: 'Fibonacci Matrix Exp',
            description: 'Matrix exponentiation O(log n) required.',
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
      case 'Strictly Increasing':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
        break;

      case 'Strictly Decreasing':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => n - i).join(' '));
        break;

      case 'Alternating Up-Down':
        buffer.writeln('$n');
        buffer.writeln(
          List.generate(
            n,
            (i) => i % 2 == 0 ? i ~/ 2 + 1 : n - i ~/ 2,
          ).join(' '),
        );
        break;

      case 'All Equal':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (_) => 5).join(' '));
        break;

      case 'Knapsack Worst Case':
        // Knapsack requires smaller N usually, but let's stick to what's possible
        int nItems = n > 10000 ? 10000 : n; // Scale down if too large
        buffer.writeln('$nItems');
        buffer.writeln(List.generate(nItems, (_) => 1).join(' ')); // weights
        buffer.writeln(List.generate(nItems, (i) => i + 1).join(' ')); // values
        buffer.writeln('${nItems ~/ 2}'); // capacity
        break;

      case 'Kadane All Negative':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => -(i + 1)).join(' '));
        break;

      case 'Coin Change Large Target':
        int coinTypes = sqrt(n).floor();
        buffer.writeln('$coinTypes');
        buffer.writeln(List.generate(coinTypes, (i) => i + 1).join(' '));
        buffer.writeln('$n'); // target
        break;

      case 'Fibonacci Matrix Exp':
        buffer.writeln('1000000000000000000'); // 10^18
        break;

      default:
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
    }

    return buffer.toString();
  }
}
