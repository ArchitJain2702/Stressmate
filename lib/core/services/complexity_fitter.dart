import 'dart:math';

/// Complexity classes that StressMate fits against.
enum ComplexityClass {
  o1('O(1)', 'Constant'),
  oLogN('O(log n)', 'Logarithmic'),
  oSqrtN('O(√n)', 'Square Root'),
  oN('O(n)', 'Linear'),
  oNLogN('O(n log n)', 'Linearithmic'),
  oNSqrtN('O(n√n)', 'N × Square Root'),
  oN2('O(n²)', 'Quadratic'),
  oN2LogN('O(n² log n)', 'Quadratic × Log'),
  oN3('O(n³)', 'Cubic'),
  o2N('O(2^n)', 'Exponential');

  const ComplexityClass(this.label, this.description);

  final String label;
  final String description;
}

class FitResult {
  final ComplexityClass complexityClass;
  final double r2; // coefficient of determination [0,1]
  final double constant; // fitted constant c such that t ≈ c * f(n)
  final bool isClear; // false when R² < 0.90

  const FitResult({
    required this.complexityClass,
    required this.r2,
    required this.constant,
    required this.isClear,
  });

  String get summary => isClear
      ? '${complexityClass.label} (R²=${r2.toStringAsFixed(3)})'
      : 'Unclear (best guess: ${complexityClass.label}, R²=${r2.toStringAsFixed(3)})';
}

/// Pure-Dart complexity curve fitter.
/// Given a list of (n, timeMs) data points, picks the best fitting complexity class.
class ComplexityFitter {
  static const double _r2Threshold = 0.90;

  /// Fits all complexity classes and returns the best-fit result.
  FitResult fit(List<int> ns, List<double> timesMs) {
    if (ns.length != timesMs.length || ns.isEmpty) {
      throw ArgumentError(
        'Complexity fitting needs equally sized, non-empty input lists.',
      );
    }
    if (timesMs.any((time) => !time.isFinite || time < 0) ||
        ns.any((n) => n < 1)) {
      throw ArgumentError(
        'Complexity fitting requires positive n and finite non-negative timings.',
      );
    }

    FitResult? best;

    for (final cls in ComplexityClass.values) {
      final result = _fitClass(cls, ns, timesMs);
      if (best == null || result.r2 > best.r2) {
        best = result;
      }
    }

    if (ns.toSet().length < 3 ||
        timesMs.every((time) => time == timesMs.first)) {
      return FitResult(
        complexityClass: best!.complexityClass,
        // R² is undefined when all observations are identical. Preserve the
        // conventional constant-curve score, but mark the classification as
        // unclear because these timings cannot distinguish complexity.
        r2: best.r2,
        constant: best.constant,
        isClear: false,
      );
    }
    return best!;
  }

  /// Extrapolates the time in milliseconds for a given n using the fit result.
  double extrapolate(FitResult fit, int n) {
    return fit.constant * _f(fit.complexityClass, n);
  }

  FitResult _fitClass(ComplexityClass cls, List<int> ns, List<double> timesMs) {
    // Compute f(n) for each data point
    final fs = ns.map((n) => _f(cls, n)).toList();

    // Compute least-squares constant: c = Σ(t_i * f_i) / Σ(f_i²)
    double num = 0.0;
    double den = 0.0;
    for (int i = 0; i < ns.length; i++) {
      num += timesMs[i] * fs[i];
      den += fs[i] * fs[i];
    }

    final c =
        (den == 0 || den.isNaN || den.isInfinite || num.isNaN || num.isInfinite)
        ? 0.0
        : num / den;

    // Compute R²
    final tMean = timesMs.reduce((a, b) => a + b) / timesMs.length;
    double ssTot = 0.0;
    double ssRes = 0.0;
    for (int i = 0; i < ns.length; i++) {
      final predicted = c * fs[i];
      ssTot += (timesMs[i] - tMean) * (timesMs[i] - tMean);
      if (predicted.isNaN || predicted.isInfinite) {
        ssRes +=
            double.maxFinite /
            2; // heavily penalize invalid predictions (like O(2^n) overflowing)
      } else {
        ssRes += (timesMs[i] - predicted) * (timesMs[i] - predicted);
      }
    }

    double r2 = ssTot == 0 ? 1.0 : 1.0 - (ssRes / ssTot);
    if (r2.isNaN || r2.isInfinite) {
      r2 = 0.0;
    }

    return FitResult(
      complexityClass: cls,
      r2: r2.clamp(0.0, 1.0),
      constant: c,
      isClear: r2 >= _r2Threshold,
    );
  }

  /// Basis function f(n) for each complexity class.
  double _f(ComplexityClass cls, int n) {
    if (n <= 0) return 1.0;
    switch (cls) {
      case ComplexityClass.o1:
        return 1.0;
      case ComplexityClass.oLogN:
        return log(n.toDouble()) / ln2;
      case ComplexityClass.oSqrtN:
        return sqrt(n.toDouble());
      case ComplexityClass.oN:
        return n.toDouble();
      case ComplexityClass.oNLogN:
        return n.toDouble() * log(n.toDouble()) / ln2;
      case ComplexityClass.oNSqrtN:
        return n.toDouble() * sqrt(n.toDouble());
      case ComplexityClass.oN2:
        return (n * n).toDouble();
      case ComplexityClass.oN2LogN:
        return (n * n).toDouble() * log(n.toDouble()) / ln2;
      case ComplexityClass.oN3:
        return (n * n * n).toDouble();
      case ComplexityClass.o2N:
        // Cap exponent to avoid overflow (only meaningful for small n)
        if (n > 60) return double.maxFinite / 2;
        return pow(2.0, n.toDouble()).toDouble();
    }
  }
}
