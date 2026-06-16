import 'dart:math' as math;

class VariableInfo {
  final String name;
  final int minVal, maxVal;
  final bool isArray, isTestCaseCount;
  final String? dependsOn;

  const VariableInfo({
    required this.name,
    required this.minVal,
    required this.maxVal,
    this.isArray = false,
    this.isTestCaseCount = false,
    this.dependsOn,
  });

  @override
  String toString() => '$name:[$minVal,$maxVal]${isArray ? "[]" : ""}';
}

class ConstraintParser {
  static const _def = 100000;

  Map<String, VariableInfo> parse(String raw) {
    final norm = _normalize(raw);
    final lines = norm.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final res = <String, VariableInfo>{};
    final deferred = <String, String>{};

    for (final line in lines) _parseLine(line, res, deferred);

    for (final e in deferred.entries) {
      final dep = res[e.value];
      final resolved = dep?.maxVal ?? _def;
      final ex = res[e.key];
      if (ex != null) {
        res[e.key] = VariableInfo(
          name: ex.name,
          minVal: ex.minVal,
          maxVal: resolved,
          isArray: ex.isArray,
          dependsOn: e.value,
          isTestCaseCount: ex.isTestCaseCount,
        );
      }
    }
    return res;
  }

  String _normalize(String s) => s
      .replaceAll('\u2264', '<=')
      .replaceAll('\u2265', '>=')
      .replaceAll('\u00d7', '*')
      .replaceAll('\u2212', '-')
      .replaceAllMapped(RegExp(r'(\d+)\^(\d+)'), (m) => '${_pow(int.parse(m.group(1)!), int.parse(m.group(2)!))}')
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m.group(1)}${m.group(2)}');

  int _pow(int b, int e) {
    int r = 1;
    for (int i = 0; i < e; i++) r *= b;
    return r;
  }

  void _parseLine(String ln, Map<String, VariableInfo> res, Map<String, String> def) {
    final pA = RegExp(r'^(\d+)\s*<=\s*([a-zA-Z_]\w*)\s*(\[\w+\])?\s*<=\s*(.+)$');
    final mA = pA.firstMatch(ln);
    if (mA != null) {
      final lo = int.tryParse(mA.group(1)!) ?? 1;
      final vn = mA.group(2)!;
      final isArr = mA.group(3) != null;
      final hi = mA.group(4)!.trim();
      final evalRes = _evalBound(hi, res);
      if (evalRes.$2 != null) def[vn] = evalRes.$2!;
      res[vn] = VariableInfo(
        name: vn,
        minVal: lo,
        maxVal: evalRes.$1,
        isArray: isArr,
        isTestCaseCount: vn == 't',
      );
      return;
    }

    final pB = RegExp(r'^([a-zA-Z_]\w*)\s*(\[\w+\])?\s*<=\s*(.+)$');
    final mB = pB.firstMatch(ln);
    if (mB != null) {
      final vn = mB.group(1)!;
      final isArr = mB.group(2) != null;
      final hi = mB.group(3)!.trim();
      final evalRes = _evalBound(hi, res);
      if (evalRes.$2 != null) def[vn] = evalRes.$2!;
      res[vn] = VariableInfo(
        name: vn,
        minVal: 1,
        maxVal: evalRes.$1,
        isArray: isArr,
        isTestCaseCount: vn == 't',
      );
    }
  }

  (int, String?) _evalBound(String expr, Map<String, VariableInfo> known) {
    expr = expr.trim();
    final asInt = int.tryParse(expr);
    if (asInt != null) return (asInt, null);
    if (RegExp(r'^[a-zA-Z_]\w*$').hasMatch(expr)) {
      return (known[expr]?.maxVal ?? _def, expr);
    }
    // Substitute known variables and eval simple arithmetic
    String sub = expr;
    for (final e in known.entries) {
      sub = sub.replaceAll(e.key, '${e.value.maxVal}');
    }
    try {
      return (_simpleEval(sub), null);
    } catch (_) {
      return (_def, null);
    }
  }

  int _simpleEval(String e) {
    // Remove spaces
    e = e.replaceAll(' ', '');
    // Handle parentheses recursively
    while (e.contains('(')) {
      e = e.replaceAllMapped(RegExp(r'\(([^()]+)\)'), (m) => '${_simpleEval(m.group(1)!)}');
    }
    // Handle * and / first
    e = _applyOps(e, ['*', '/']);
    // Then + and -
    e = _applyOps(e, ['+', '-']);
    return int.tryParse(e) ?? _def;
  }

  String _applyOps(String e, List<String> ops) {
    for (final op in ops) {
      final parts = e.split(op);
      if (parts.length > 1) {
        int result = int.tryParse(parts[0]) ?? _def;
        for (int i = 1; i < parts.length; i++) {
          final v = int.tryParse(parts[i]) ?? _def;
          if (op == '*') {
            result *= v;
          } else if (op == '/') {
            result = result ~/ v;
          } else if (op == '+') {
            result += v;
          } else {
            result -= v;
          }
        }
        return result.toString();
      }
    }
    return e;
  }
}
