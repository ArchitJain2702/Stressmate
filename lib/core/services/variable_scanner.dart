import 'cpp_source_utils.dart';

class VariableScanner {
  /// Scans C++ code for input variables read via cin or scanf.
  /// Returns a set of variable names.
  Set<String> scanVariables(String code) {
    final variables = <String>{};

    // Remove comments to avoid false positives
    final codeWithoutComments = stripCppComments(code);

    // Match cin >> a >> b >> c;
    final cinRegex = RegExp(r'cin\s*>>\s*([^;]+);');
    for (final match in cinRegex.allMatches(codeWithoutComments)) {
      final varsStr = match.group(1) ?? '';
      final vars = varsStr.split('>>').map((v) => v.trim());
      for (final v in vars) {
        final base = _baseVariable(v);
        if (base != null) {
          variables.add(base);
        }
      }
    }

    // Match scanf("%d %d", &a, &b);
    final scanfRegex = RegExp(r'scanf\s*\(\s*"[^"]*"\s*,\s*([^;]+)\);');
    for (final match in scanfRegex.allMatches(codeWithoutComments)) {
      final argsStr = match.group(1) ?? '';
      final args = argsStr.split(',').map((a) => a.trim());
      for (final a in args) {
        if (a.startsWith('&')) {
          final base = _baseVariable(a.substring(1).trim());
          if (base != null) {
            variables.add(base);
          }
        }
      }
    }

    return variables;
  }

  String? _baseVariable(String expression) {
    final base = expression.trim().replaceFirst(RegExp(r'^&'), '').trim();
    return RegExp(
      r'^([a-zA-Z_]\w*)(?:\s*\[[^\]]+\])?$',
    ).firstMatch(base)?.group(1);
  }
}
