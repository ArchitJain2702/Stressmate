class VariableInfo {
  final String name;
  final int minVal;
  final int maxVal;
  final bool isArray;
  final bool isTestCaseCount;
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
  String toString() => '$name:[$minVal,$maxVal]${isArray ? '[]' : ''}';
}

/// Parses constraints such as `1 <= n <= 10^5` and `m <= n - 1`.
/// Invalid or unsupported lines fail loudly instead of silently using defaults.
class ConstraintParser {
  Map<String, VariableInfo> parse(String raw) {
    final result = <String, VariableInfo>{};
    final lines = raw
        .replaceAll('\u2264', '<=')
        .replaceAll('\u2265', '>=')
        .replaceAll('\u00d7', '*')
        .replaceAll('\u2212', '-')
        .split('\n');

    for (var index = 0; index < lines.length; index++) {
      final line = lines[index].replaceFirst(RegExp(r'\s+#.*$'), '').trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final lowerMatch = RegExp(
        r'^(\d[\d,]*)\s*<=\s*([A-Za-z_]\w*)\s*(\[[^\]]+\])?\s*<=\s*(.+)$',
      ).firstMatch(line);
      final upperMatch = RegExp(
        r'^([A-Za-z_]\w*)\s*(\[[^\]]+\])?\s*<=\s*(.+)$',
      ).firstMatch(line);

      late final String name;
      late final int min;
      late final String upperExpression;
      late final bool isArray;
      if (lowerMatch != null) {
        min = int.parse(lowerMatch.group(1)!.replaceAll(',', ''));
        name = lowerMatch.group(2)!;
        isArray = lowerMatch.group(3) != null;
        upperExpression = lowerMatch.group(4)!.trim();
      } else if (upperMatch != null) {
        name = upperMatch.group(1)!;
        isArray = upperMatch.group(2) != null;
        min = 1;
        upperExpression = upperMatch.group(3)!.trim();
      } else {
        throw FormatException(
          'Invalid constraint on line ${index + 1}: "$line". Use `1 <= n <= 100000` or `n <= 100000`.',
        );
      }

      final dependency = RegExp(r'^[A-Za-z_]\w*$').hasMatch(upperExpression)
          ? upperExpression
          : null;
      final max = _ExpressionParser(upperExpression, result).parse();
      if (min < 0 || max < min) {
        throw FormatException(
          'Constraint for $name must have a non-negative minimum no greater than its maximum.',
        );
      }
      result[name] = VariableInfo(
        name: name,
        minVal: min,
        maxVal: max,
        isArray: isArray,
        isTestCaseCount: name == 't',
        dependsOn: dependency,
      );
    }
    return result;
  }
}

class _ExpressionParser {
  _ExpressionParser(String expression, this.variables)
    : _tokens = _tokenize(expression);

  final Map<String, VariableInfo> variables;
  final List<String> _tokens;
  int _position = 0;

  int parse() {
    final value = _sum();
    if (_position != _tokens.length)
      throw FormatException(
        'Unexpected token "${_tokens[_position]}" in constraint expression.',
      );
    if (value < 0 || value > 0x7fffffff)
      throw const FormatException(
        'Constraint value is outside the supported 32-bit range.',
      );
    return value;
  }

  int _sum() {
    var value = _product();
    while (_take('+') || _take('-')) {
      final operator = _tokens[_position - 1];
      final rhs = _product();
      value = operator == '+' ? value + rhs : value - rhs;
    }
    return value;
  }

  int _product() {
    var value = _power();
    while (_take('*') || _take('/')) {
      final operator = _tokens[_position - 1];
      final rhs = _power();
      if (operator == '/' && rhs == 0)
        throw const FormatException(
          'Division by zero in constraint expression.',
        );
      value = operator == '*' ? value * rhs : value ~/ rhs;
      if (value > 0x7fffffff)
        throw const FormatException(
          'Constraint expression exceeds the supported 32-bit range.',
        );
    }
    return value;
  }

  int _power() {
    final base = _atom();
    if (!_take('^')) return base;
    final exponent = _power();
    if (exponent > 31)
      throw const FormatException('Constraint exponent is too large.');
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= base;
      if (value > 0x7fffffff)
        throw const FormatException(
          'Constraint expression exceeds the supported 32-bit range.',
        );
    }
    return value;
  }

  int _atom() {
    if (_take('-')) return -_atom();
    if (_take('(')) {
      final value = _sum();
      if (!_take(')'))
        throw const FormatException(
          'Missing closing parenthesis in constraint expression.',
        );
      return value;
    }
    if (_position >= _tokens.length)
      throw const FormatException(
        'Expected a number in constraint expression.',
      );
    final token = _tokens[_position++];
    final number = int.tryParse(token.replaceAll(',', ''));
    if (number != null) return number;
    final variable = variables[token];
    if (variable == null)
      throw FormatException(
        'Unknown variable "$token" in constraint expression. Define it first.',
      );
    return variable.maxVal;
  }

  bool _take(String token) {
    if (_position >= _tokens.length || _tokens[_position] != token)
      return false;
    _position++;
    return true;
  }

  static List<String> _tokenize(String expression) {
    final tokens = <String>[];
    final matcher = RegExp(r'\s*([A-Za-z_]\w*|\d[\d,]*|[()+\-*/^])');
    var position = 0;
    for (final match in matcher.allMatches(expression)) {
      if (match.start != position)
        throw FormatException(
          'Unsupported syntax in constraint expression "$expression".',
        );
      tokens.add(match.group(1)!);
      position = match.end;
    }
    if (position != expression.length || tokens.isEmpty)
      throw FormatException('Invalid constraint expression "$expression".');
    return tokens;
  }
}
