import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/complexity_fitter.dart';

void main() {
  group('ComplexityFitter', () {
    final fitter = ComplexityFitter();

    // Synthetic timing: t_i = baseMultiplier * f(n_i)
    List<double> syntheticTimes(List<int> ns, double Function(int) fn) {
      return ns.map((n) => fn(n)).toList();
    }

    test('fits O(n) correctly', () {
      final ns = [100, 500, 1000, 5000, 10000, 50000, 100000];
      final times = syntheticTimes(ns, (n) => n * 0.001);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oN));
      expect(result.r2, greaterThan(0.99));
      expect(result.isClear, isTrue);
    });

    test('fits O(n²) correctly', () {
      final ns = [100, 500, 1000, 2000, 5000];
      final times = syntheticTimes(ns, (n) => n * n * 0.000001);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oN2));
      expect(result.r2, greaterThan(0.99));
      expect(result.isClear, isTrue);
    });

    test('fits O(n log n) correctly', () {
      final ns = [100, 500, 1000, 5000, 10000, 50000];
      final times = syntheticTimes(ns, (n) => n * log(n.toDouble()) * 0.0001);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oNLogN));
      expect(result.r2, greaterThan(0.98));
      expect(result.isClear, isTrue);
    });

    test('fits O(n³) correctly', () {
      final ns = [10, 20, 50, 100, 200];
      final times = syntheticTimes(ns, (n) => n * n * n * 0.0000001);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oN3));
      expect(result.r2, greaterThan(0.99));
      expect(result.isClear, isTrue);
    });

    test('fits O(log n) correctly', () {
      final ns = [100, 500, 1000, 5000, 10000, 50000, 100000];
      final times = syntheticTimes(ns, (n) => log(n.toDouble()) * 0.01);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oLogN));
      expect(result.r2, greaterThan(0.95));
    });

    test('fits O(sqrt n) correctly', () {
      final ns = [100, 500, 1000, 5000, 10000, 50000];
      final times = syntheticTimes(ns, (n) => sqrt(n.toDouble()) * 0.01);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.oSqrtN));
      expect(result.r2, greaterThan(0.95));
    });

    test('fits O(1) correctly', () {
      final ns = [100, 500, 1000, 5000, 10000];
      final times = syntheticTimes(ns, (n) => 5.0);
      final result = fitter.fit(ns, times);
      expect(result.complexityClass, equals(ComplexityClass.o1));
      expect(result.r2, greaterThan(0.99));
      expect(result.isClear, isFalse);
    });

    test('handles single data point without crashing', () {
      final result = fitter.fit([1000], [15.0]);
      expect(result.complexityClass, isA<ComplexityClass>());
    });

    test('summary string includes R² value', () {
      final ns = [100, 500, 1000, 5000, 10000];
      final times = syntheticTimes(ns, (n) => n * 0.001);
      final result = fitter.fit(ns, times);
      expect(result.summary, contains('R²'));
    });

    test('FitResult.isClear is true only when R² >= 0.90', () {
      // Perfect linear fit → isClear = true
      final ns = [100, 500, 1000, 5000, 10000];
      final times = syntheticTimes(ns, (n) => n * 0.001);
      final result = fitter.fit(ns, times);
      expect(result.isClear, equals(result.r2 >= 0.90));
    });
  });
}
