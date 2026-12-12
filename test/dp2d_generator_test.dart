import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/generators/dp2d_generator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/services/execution_engine.dart';

void main() {
  group('Dp2dGenerator Tests', () {
    final generator = Dp2dGenerator();
    final constraints = {
      'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 1000),
    };
    final engine = MinimalExecutionEngine();

    const cppCode = '''
#include <iostream>
#include <string>
using namespace std;
int main() {
  int n, m;
  if (!(cin >> n >> m)) return 0;
  string s;
  while(cin >> s) {}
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
