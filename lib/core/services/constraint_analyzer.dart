import 'dart:math' as math;
import 'constraint_parser.dart';

class ConstraintAnalyzer {
  static String analyzeRequiredComplexity(
    Map<String, VariableInfo> constraints,
  ) {
    if (constraints.isEmpty) return 'Unknown';

    int maxN = 0;
    int t = 1;

    for (final v in constraints.values) {
      if (v.isTestCaseCount) {
        t = v.maxVal;
      } else {
        maxN = math.max(maxN, v.maxVal);
      }
    }

    final budgetPerTest = 100000000 / math.max(1, t);
    final n = maxN.toDouble();
    if (n <= 10) return 'O(n!) or O(2^n)';
    if (n <= 20 && math.pow(2, n) <= budgetPerTest) return 'O(2^n) or O(n!)';
    if (math.pow(n, 3) <= budgetPerTest) return 'O(n^3)';
    if (n * n * math.log(n) / math.ln2 <= budgetPerTest) return 'O(n^2 log n)';
    if (n * n <= budgetPerTest) return 'O(n^2)';
    if (n * math.log(n) / math.ln2 <= budgetPerTest) return 'O(n log n)';
    if (n <= budgetPerTest) return 'O(n)';
    return 'O(log n) or O(sqrt n)';
  }
}
