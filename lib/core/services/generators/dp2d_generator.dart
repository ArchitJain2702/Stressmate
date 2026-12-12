import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class Dp2dGenerator extends AdversarialGenerator {
  Dp2dGenerator()
    : super(
        categoryName: 'DP (2D)',
        profiles: [
          AdversarialProfile(
            name: 'Maximum Square Grid',
            description: 'O(n^2) DP states. MLE/TLE test.',
          ),
          AdversarialProfile(
            name: 'Single Row',
            description: '2D DP degenerates to 1D.',
          ),
          AdversarialProfile(
            name: 'Single Column',
            description: 'Tests row/col index consistency.',
          ),
          AdversarialProfile(
            name: 'All Zeros',
            description: 'Tests DP initialization dp[0][j].',
          ),
          AdversarialProfile(
            name: 'All Maximum Values',
            description: 'Path sum overflow INT_MAX.',
          ),
          AdversarialProfile(
            name: 'Checkerboard',
            description: 'Alternating obstacle pattern.',
          ),
          AdversarialProfile(
            name: 'LCS Worst Case',
            description: 'Every DP cell computed non-trivially.',
          ),
          AdversarialProfile(
            name: 'Edit Distance Worst Case',
            description: 'Maximum DP cell work.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 1000;
    n = min(n, 2000); // Cap for 2D to avoid huge output files

    final buffer = StringBuffer();
    final rng = Random(42);

    switch (profile.name) {
      case 'Maximum Square Grid':
        buffer.writeln('$n $n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(List.generate(n, (_) => rng.nextInt(9) + 1).join(' '));
        }
        break;

      case 'Single Row':
        buffer.writeln('1 $n');
        buffer.writeln(List.generate(n, (_) => rng.nextInt(100)).join(' '));
        break;

      case 'Single Column':
        buffer.writeln('$n 1');
        for (int i = 0; i < n; i++) {
          buffer.writeln('${rng.nextInt(100)}');
        }
        break;

      case 'All Zeros':
        buffer.writeln('$n $n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(List.generate(n, (_) => 0).join(' '));
        }
        break;

      case 'All Maximum Values':
        buffer.writeln('$n $n');
        int maxVal = constraints['a']?.maxVal ?? 1000000000;
        for (int i = 0; i < n; i++) {
          buffer.writeln(List.generate(n, (_) => maxVal).join(' '));
        }
        break;

      case 'Checkerboard':
        buffer.writeln('$n $n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(List.generate(n, (j) => (i + j) % 2).join(' '));
        }
        break;

      case 'LCS Worst Case':
        int lcsN = min(n, 5000); // Cap LCS to 5000 to prevent timeout
        buffer.writeln('$lcsN $lcsN'); // We use n m for strings length here
        buffer.writeln(List.filled(lcsN, 'a').join());
        buffer.writeln('${List.filled(lcsN - 1, 'b').join()}a');
        break;

      case 'Edit Distance Worst Case':
        int edN = min(n, 5000);
        buffer.writeln('$edN $edN');
        buffer.writeln(List.filled(edN, 'a').join());
        buffer.writeln(List.filled(edN, 'b').join());
        break;

      default:
        buffer.writeln('$n $n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(List.generate(n, (_) => 1).join(' '));
        }
    }

    return buffer.toString();
  }
}
