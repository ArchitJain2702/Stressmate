import 'dart:math' as math;
import 'constraint_parser.dart';

class ConstraintAnalyzer {
  static String analyzeRequiredComplexity(Map<String, VariableInfo> constraints) {
    if (constraints.isEmpty) return 'Unknown';

    int maxOperations = 100000000; // General budget is ~10^8 ops/sec
    int maxN = 0;
    int t = 1;

    for (final v in constraints.values) {
      if (v.isTestCaseCount) {
        t = v.maxVal;
      } else {
        maxN = math.max(maxN, v.maxVal);
      }
    }
    
    // For grid problems or multi-variable, we might just look at the largest variable 
    // unless they multiply. For now, maxN is a good heuristic.
    
    int budgetPerTest = maxOperations ~/ math.max(1, t);

    if (maxN <= 10) return 'O(n!) or O(2^n)';
    if (maxN <= 20) return 'O(2^n) or O(n!)';
    if (maxN <= 100) return 'O(n^3)';
    if (maxN <= 1000) return 'O(n^2) or O(n^2 log n)';
    if (maxN <= 5000) return 'O(n^2)';
    if (maxN <= 100000) return 'O(n log n)';
    if (maxN <= 1000000) return 'O(n) or O(n log n)';
    if (maxN <= 10000000) return 'O(n)';
    return 'O(log n) or O(sqrt n)';
  }
}
