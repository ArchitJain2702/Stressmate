// No math needed

import 'constraint_parser.dart';
import 'cpp_source_utils.dart';

class ScanFinding {
  final String ruleId, patternName, whyItSlow, fix;
  final String severity; // 'HIGH', 'MEDIUM', 'LOW'
  const ScanFinding({
    required this.ruleId,
    required this.patternName,
    required this.severity,
    required this.whyItSlow,
    required this.fix,
  });
}

class CodeScanner {
  List<ScanFinding> scan(String code, Map<String, VariableInfo> constraints) {
    final rules = [
      _SC01(),
      _SC02(),
      _SC03(),
      _SC04(),
      _SC05(),
      _SC06(),
      _SC07(),
      _SC08(),
      _SC09(),
      _SC10(),
      _SC11(),
      _SC12(),
      _SC13(),
      _SC14(),
      _SC15(),
      _SC16(),
    ];
    return rules
        .map((r) => r.detect(stripCppComments(code), constraints))
        .whereType<ScanFinding>()
        .toList();
  }
}

abstract class _ScannerRule {
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints);
}

class _SC01 extends _ScannerRule {
  bool _isRecursive(String code, String fnName) =>
      code.indexOf('$fnName(', code.indexOf('$fnName(') + fnName.length + 1) >
      0;

  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final fnR = RegExp(r'(\w+)\s*\([^)]*int[^)]*\)\s*\{', multiLine: true);
    for (final m in fnR.allMatches(code)) {
      final fn = m.group(1)!;
      if (_isRecursive(code, fn) &&
          (code.contains('adj[') ||
              code.contains('visited') ||
              code.contains('graph'))) {
        return const ScanFinding(
          ruleId: 'SC-01',
          patternName: 'Recursive DFS/BFS',
          severity: 'HIGH',
          whyItSlow: 'Stack overflow on chain/skewed tree at depth n',
          fix: 'Iterative DFS with explicit stack',
        );
      }
    }
    return null;
  }
}

class _SC02 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    if (code.contains('unordered_map') || code.contains('unordered_set')) {
      return const ScanFinding(
        ruleId: 'SC-02',
        patternName: 'unordered_map usage',
        severity: 'LOW',
        whyItSlow:
            'Hash tables have worst-case collision behavior; this is input and hash dependent, not an automatic performance bug.',
        fix:
            'Keep unordered containers unless inputs are adversarial; consider a hardened hash only when the threat model warrants it.',
      );
    }
    return null;
  }
}

class _SC03 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final r = RegExp(
      r'\b\w+\s*\([^;{}]*\bvector\s*<[^;{}]*>\s+\w+\s*(?=[,)])',
      multiLine: true,
    );
    if (r.hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-03',
        patternName: 'Vector by value in function',
        severity: 'MEDIUM',
        whyItSlow: 'O(n) copy on every function call',
        fix: 'Change to const vector& parameter',
      );
    }
    return null;
  }
}

class _SC04 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    if (RegExp(r'\bpow\s*\(').hasMatch(code) &&
        !RegExp(r'#\s*include\s*<cmath>').hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-04',
        patternName: 'pow() on integers',
        severity: 'MEDIUM',
        whyItSlow: 'Floating point precision loss for large exponents',
        fix: 'Use binary exponentiation',
      );
    }
    return null;
  }
}

class _SC05 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final kw =
        code.contains('bubble_sort') ||
        code.contains('bubbleSort') ||
        code.contains('insertion_sort');
    final nestedSwap = RegExp(
      r'for\s*\([^)]*\)\s*\{[^{}]*for\s*\([^)]*\)\s*\{[^{}]*swap\s*\(',
      dotAll: true,
    ).hasMatch(code);
    final nested = kw || nestedSwap;
    if (nested || kw) {
      return ScanFinding(
        ruleId: 'SC-05',
        patternName: 'Bubble/Insertion Sort',
        severity: kw ? 'MEDIUM' : 'LOW',
        whyItSlow:
            'A nested swap loop may be quadratic; verify that the loop is sorting the full input.',
        fix:
            'If this is a general sort, compare against std::sort() or another O(n log n) method.',
      );
    }
    return null;
  }
}

class _SC06 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final r = RegExp(r'int\s+\w+\s*\[(\d+)\]\s*\[(\d+)\]');
    final m = r.firstMatch(code);
    if (m != null &&
        int.parse(m.group(1)!) >= 1000 &&
        int.parse(m.group(2)!) >= 1000) {
      return const ScanFinding(
        ruleId: 'SC-06',
        patternName: 'Adjacency Matrix',
        severity: 'HIGH',
        whyItSlow:
            'O(n^2) space. O(n^2) BFS/DFS traversal even on sparse graphs',
        fix: 'Switch to vector<vector<int>> adjacency list',
      );
    }
    return null;
  }
}

class _SC07 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    if (code.contains('cin') &&
        !code.contains('sync_with_stdio') &&
        !code.contains('ios_base::sync')) {
      return const ScanFinding(
        ruleId: 'SC-07',
        patternName: 'Slow I/O',
        severity: 'MEDIUM',
        whyItSlow: 'Missing fast I/O can be 5-10x slower on large inputs',
        fix: 'Add ios::sync_with_stdio(false); cin.tie(0); at start of main()',
      );
    }
    return null;
  }
}

class _SC08 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final maxN = constraints['n']?.maxVal ?? 0;
    if (maxN < 10000) return null;
    if (RegExp(r'\bint\s+(sum|ans|result|total|res|count)\b').hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-08',
        patternName: 'Integer overflow',
        severity: 'HIGH',
        whyItSlow: 'int on large values can silently overflow',
        fix: 'Declare as long long',
      );
    }
    return null;
  }
}

class _SC09 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final needsMod = code.contains('1000000007') || code.contains('998244353');
    final hasMod = code.contains('%');
    if (needsMod && !hasMod) {
      return const ScanFinding(
        ruleId: 'SC-09',
        patternName: 'Missing MOD',
        severity: 'HIGH',
        whyItSlow: 'Missing % MOD when required causes silent overflow',
        fix: 'Add % MOD after every addition/multiplication',
      );
    }
    return null;
  }
}

class _SC10 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final manualGCD = RegExp(r'while\s*\([^)]*%', dotAll: true).hasMatch(code);
    final inLoop = RegExp(
      r'for.*while|while.*for|for.*for',
      dotAll: true,
    ).hasMatch(code);
    if (manualGCD && inLoop) {
      return const ScanFinding(
        ruleId: 'SC-10',
        patternName: 'Naive GCD Loop',
        severity: 'MEDIUM',
        whyItSlow: 'O(max(a,b)) steps instead of O(log(min(a,b)))',
        fix: 'Use std::gcd()',
      );
    }
    return null;
  }
}

class _SC11 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final r = RegExp(
      r'(for|while)[^{]*\{[^}]*string[^}]*\+=[^}]*\}',
      dotAll: true,
    );
    if (r.hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-11',
        patternName: 'String Concat Loop',
        severity: 'MEDIUM',
        whyItSlow: 'O(n^2) due to string reallocation and copying',
        fix: 'Use stringstream or reserve + push_back',
      );
    }
    return null;
  }
}

class _SC12 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final r = RegExp(r'(\w+)\s*\(int\s+\w+,\s*int\s+\w+\)');
    final hasMemo = code.contains('dp[') || code.contains('memo[');
    final m = r.firstMatch(code);
    if (m != null && !hasMemo && code.indexOf('${m.group(1)!}(', m.end) > 0) {
      return const ScanFinding(
        ruleId: 'SC-12',
        patternName: 'Recursion without memo',
        severity: 'HIGH',
        whyItSlow: 'Exponential recomputation',
        fix: 'Add memoization or dp array',
      );
    }
    return null;
  }
}

class _SC13 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final hasMap = RegExp(r'map<int').hasMatch(code);
    final maxVal = constraints.values
        .where((v) => !v.isArray)
        .map((v) => v.maxVal)
        .fold(0, (a, b) => a > b ? a : b);
    if (hasMap && maxVal > 0 && maxVal <= 1000000) {
      return const ScanFinding(
        ruleId: 'SC-13',
        patternName: 'Map for Small Int Keys',
        severity: 'LOW',
        whyItSlow: 'O(log n) instead of O(1) array',
        fix: 'Replace with direct array',
      );
    }
    return null;
  }
}

class _SC14 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final hasCin = code.contains('cin') || code.contains('cout');
    final hasScanf = code.contains('scanf') || code.contains('printf');
    if (hasCin && hasScanf) {
      return const ScanFinding(
        ruleId: 'SC-14',
        patternName: 'Mixed I/O',
        severity: 'MEDIUM',
        whyItSlow: 'Undefined behavior after sync_with_stdio(false)',
        fix: 'Use only one I/O method',
      );
    }
    return null;
  }
}

class _SC15 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final maxN = constraints['n']?.maxVal ?? 0;
    if (maxN <= 5000) return null;
    final r = RegExp(
      r'for[^;]+;[^;]+<[^n]*n[^;]*;[^)]+\)[^{]*\{[^}]*for[^;]+;[^;]+<[^n]*n',
      dotAll: true,
    );
    if (r.hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-15',
        patternName: 'Nested loop O(n^2) on large n',
        severity: 'HIGH',
        whyItSlow: 'O(n^2) operations will TLE for n > 5000',
        fix: 'Profile which loop can be optimized',
      );
    }
    return null;
  }
}

class _SC16 extends _ScannerRule {
  @override
  ScanFinding? detect(String code, Map<String, VariableInfo> constraints) {
    final r = RegExp(
      r'(sort|stable_sort)[\s\S]{0,200}return\s+\w+\s*-\s*\w+',
      dotAll: true,
    );
    if (r.hasMatch(code)) {
      return const ScanFinding(
        ruleId: 'SC-16',
        patternName: 'Comparator Subtraction',
        severity: 'MEDIUM',
        whyItSlow: 'return a-b overflows when a=INT_MAX and b=INT_MIN',
        fix: 'return a < b',
      );
    }
    return null;
  }
}
