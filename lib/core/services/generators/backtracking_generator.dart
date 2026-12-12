import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class BacktrackingGenerator extends AdversarialGenerator {
  BacktrackingGenerator()
    : super(
        categoryName: 'Backtracking',
        profiles: [
          AdversarialProfile(
            name: 'Fibonacci No Memo',
            description: 'fib(40) without memo: 2^40 calls=TLE.',
          ),
          AdversarialProfile(
            name: 'N-Queens',
            description: 'N-Queens n=13. Without pruning: 13!=6B calls.',
          ),
          AdversarialProfile(
            name: 'Subset Sum',
            description:
                'Partition problem. Without pruning+ordering: 2^20 subsets.',
          ),
          AdversarialProfile(
            name: 'Permutation Generation',
            description: '8!=40320. Tests visited[] mark/unmark.',
          ),
          AdversarialProfile(
            name: 'Sudoku Hardest',
            description:
                'Arto Inkala hardest Sudoku. Backtracking without constraint propagation extremely slow.',
          ),
          AdversarialProfile(
            name: 'TSP Bitmask DP',
            description: 'Without bitmask DP: O(15!)=1.3T ops = impossible.',
          ),
          AdversarialProfile(
            name: 'Combination Sum',
            description: 'Without pruning+sorting+early stop: exponential.',
          ),
          AdversarialProfile(
            name: 'Word Break Problem',
            description: 'Without memo: exponential.',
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
      case 'Fibonacci No Memo':
        buffer.writeln('40');
        break;

      case 'N-Queens':
        buffer.writeln('13');
        break;

      case 'Subset Sum':
        buffer.writeln('20');
        buffer.writeln(List.generate(20, (i) => i + 1).join(' '));
        buffer.writeln(
          '210',
        ); // sum of 1..20 is 210, so subset sum to 210/2=105... wait spec says target=210.
        break;

      case 'Permutation Generation':
        buffer.writeln('8');
        break;

      case 'Sudoku Hardest':
        // Arto Inkala's hardest Sudoku (zero for empty)
        String sudoku =
            '800000000003600000070090200050007000000045700000100030001000068008500010090000400';
        for (int i = 0; i < 9; i++) {
          buffer.writeln(
            sudoku.substring(i * 9, i * 9 + 9).split('').join(' '),
          );
        }
        break;

      case 'TSP Bitmask DP':
        buffer.writeln('15');
        for (int i = 0; i < 15; i++) {
          buffer.writeln(
            List.generate(
              15,
              (j) => i == j ? 0 : rng.nextInt(100) + 1,
            ).join(' '),
          );
        }
        break;

      case 'Combination Sum':
        int cands = min(30, max(2, sqrt(n).floor()));
        buffer.writeln('$cands');
        buffer.writeln(List.generate(cands, (i) => i + 1).join(' '));
        buffer.writeln('${min(n, 1000)}');
        break;

      case 'Word Break Problem':
        int k = min(100, max(2, sqrt(n).floor()));
        buffer.writeln('$k');
        for (int i = 0; i < k; i++) {
          // Words of length 2-5
          int len = rng.nextInt(4) + 2;
          buffer.writeln(
            List.generate(
              len,
              (_) => String.fromCharCode(97 + rng.nextInt(3)),
            ).join(),
          ); // Small alphabet to cause overlapping subproblems
        }
        buffer.writeln(List.filled(min(n, 1000), 'a').join()); // Target string
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
