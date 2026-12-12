import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/generators/strings_generator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/services/execution_engine.dart';

void main() {
  group('StringsGenerator Tests', () {
    final generator = StringsGenerator();
    final constraints = {
      'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 100000),
    };
    final engine = MinimalExecutionEngine();

    const cppCode = '''
#include <iostream>
#include <string>
using namespace std;
int main() {
  int n;
  if (!(cin >> n)) return 0;
  // Some profiles have n m, let's just read until string is found
  // Or since strings might have multiple lines, let's read the rest as strings
  string s;
  while (cin >> s) {}
  cout << "Success";
  return 0;
}
''';

    for (var profile in generator.profiles) {
      test('Profile: ${profile.name}', () async {
        final stopwatch = Stopwatch()..start();
        final output = generator.generate(profile, constraints);
        stopwatch.stop();

        expect(output.isNotEmpty, true, reason: 'Output should not be empty');

        final lines = output.trim().split('\n');
        // First line is either `n` or `n m`
        final firstLine = lines[0].trim().split(' ');
        expect(
          firstLine[0],
          '100000',
          reason: 'First token of first line should be exactly n',
        );

        expect(
          stopwatch.elapsedMilliseconds < 500,
          true,
          reason:
              'Generation took \${stopwatch.elapsedMilliseconds}ms, which is > 500ms',
        );

        final result = await engine.compileAndRun(
          cppCode: cppCode,
          stdinContent: output,
        );
        expect(
          result.success,
          true,
          reason: 'C++ execution failed: \${result.error}',
        );
        expect(result.output, 'Success');
      });
    }
  });
}
