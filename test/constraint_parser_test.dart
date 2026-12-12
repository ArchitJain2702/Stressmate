import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/constraint_parser.dart';

void main() {
  final parser = ConstraintParser();

  test('parses bounds, thousand separators, powers, and prior variables', () {
    final constraints = parser.parse(
      '1 <= t <= 100\n1 <= n <= 10^5\nm <= n - 1\n1 <= a[i] <= 1,000',
    );
    expect(constraints['t']?.maxVal, 100);
    expect(constraints['n']?.maxVal, 100000);
    expect(constraints['m']?.maxVal, 99999);
    expect(constraints['a']?.isArray, isTrue);
    expect(constraints['a']?.maxVal, 1000);
  });

  test(
    'rejects malformed, unknown, and invalid arithmetic instead of guessing',
    () {
      expect(() => parser.parse('n is very large'), throwsFormatException);
      expect(() => parser.parse('n <= unknown'), throwsFormatException);
      expect(() => parser.parse('n <= 10 / 0'), throwsFormatException);
      expect(() => parser.parse('5 <= n <= 2'), throwsFormatException);
    },
  );
}
