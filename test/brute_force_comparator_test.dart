import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/brute_force_comparator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/models/scale_result.dart';

/// A correct solution: reads n numbers, outputs their sum.
const _correctSolution = r'''
#include <iostream>
using namespace std;
int main() {
  int t;
  cin >> t;
  while (t--) {
    int n;
    cin >> n;
    long long sum = 0;
    for (int i = 0; i < n; i++) {
      int x; cin >> x; sum += x;
    }
    cout << sum << "\n";
  }
  return 0;
}
''';

/// A BUGGY solution: off-by-one — reads n-1 numbers instead of n.
const _buggyOptimized = r'''
#include <iostream>
using namespace std;
int main() {
  int t;
  cin >> t;
  while (t--) {
    int n;
    cin >> n;
    long long sum = 0;
    for (int i = 0; i < n - 1; i++) {  // BUG: reads n-1 elements
      int x; cin >> x; sum += x;
    }
    cout << sum << "\n";
  }
  return 0;
}
''';

/// A correct solution (same as brute, should produce zero mismatches).
const _correctOptimized = r'''
#include <iostream>
using namespace std;
int main() {
  int t;
  cin >> t;
  while (t--) {
    int n;
    cin >> n;
    long long sum = 0;
    for (int i = 0; i < n; i++) {
      int x; cin >> x; sum += x;
    }
    cout << sum << "\n";
  }
  return 0;
}
''';

String _buildInput(int n, int t, bool degenerate) {
  final buf = StringBuffer();
  buf.writeln(t);
  for (int tc = 0; tc < t; tc++) {
    final actualN = degenerate ? 1 : n;
    buf.write('$actualN');
    for (int i = 0; i < actualN; i++) {
      buf.write(' ${i + 1}');
    }
    buf.writeln();
  }
  return buf.toString();
}

void main() {
  group('BruteForceComparator', () {
    // Keep native subprocess tests focused and fast; production keeps the full
    // 1,000-round comparison budget.
    final comparator = BruteForceComparator(maxRounds: 20);

    final constraints = ConstraintParser().parse('1 <= t <= 5\n1 <= n <= 20');

    test(
      'detects mismatches between buggy and correct solution',
      () async {
        final dirs = await comparator.compileBoth(
          _buggyOptimized,
          _correctSolution,
        );
        try {
          final result = await comparator.compare(
            optDir: dirs['opt']!,
            bruteDir: dirs['brute']!,
            constraints: constraints,
            inputGenerator: _buildInput,
          );

          expect(
            result.hasMismatches,
            isTrue,
            reason: 'Buggy solution should produce at least one mismatch',
          );
          expect(result.verdict, equals(Verdict.wrongAnswer));
          expect(result.mismatches.first.input, isNotEmpty);
          expect(result.mismatches.first.outputA, isNotEmpty);
          expect(result.mismatches.first.outputB, isNotEmpty);
          // Round number is 1-indexed
          expect(result.mismatches.first.roundNumber, greaterThanOrEqualTo(1));
        } finally {
          comparator.cleanup(dirs['opt']!);
          comparator.cleanup(dirs['brute']!);
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test(
      'produces zero mismatches for identical solutions',
      () async {
        final dirs = await comparator.compileBoth(
          _correctOptimized,
          _correctSolution,
        );
        try {
          final result = await comparator.compare(
            optDir: dirs['opt']!,
            bruteDir: dirs['brute']!,
            constraints: constraints,
            inputGenerator: _buildInput,
          );

          expect(
            result.hasMismatches,
            isFalse,
            reason: 'Identical solutions should produce no mismatches',
          );
          expect(result.verdict, equals(Verdict.safe));
          expect(result.roundsCompleted, greaterThan(0));
        } finally {
          comparator.cleanup(dirs['opt']!);
          comparator.cleanup(dirs['brute']!);
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test('compileBoth throws on invalid C++ code', () async {
      expect(
        () => comparator.compileBoth('this is not cpp code', _correctSolution),
        throwsA(isA<Exception>()),
      );
    });

    test(
      'mismatch roundNumber is positive',
      () async {
        final dirs = await comparator.compileBoth(
          _buggyOptimized,
          _correctSolution,
        );
        try {
          final result = await comparator.compare(
            optDir: dirs['opt']!,
            bruteDir: dirs['brute']!,
            constraints: constraints,
            inputGenerator: _buildInput,
          );
          for (final m in result.mismatches) {
            expect(m.roundNumber, greaterThan(0));
          }
        } finally {
          comparator.cleanup(dirs['opt']!);
          comparator.cleanup(dirs['brute']!);
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}
