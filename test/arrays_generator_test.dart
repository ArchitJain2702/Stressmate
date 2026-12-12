import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/generators/arrays_generator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/services/execution_engine.dart';

void main() {
  group('ArraysGenerator Tests', () {
    final generator = ArraysGenerator();
    final constraints = {
      'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 100000),
      'a': const VariableInfo(
        name: 'a',
        minVal: 1,
        maxVal: 1000000000,
        isArray: true,
      ),
    };
    final engine = MinimalExecutionEngine();

    const cppCode = '''
#include <iostream>
#include <vector>
using namespace std;
int main() {
  int n;
  if (!(cin >> n)) return 0;
  vector<int> a(n);
  for(int i=0; i<n; i++) {
    cin >> a[i];
  }
  cout << "Success: " << n;
  return 0;
}
''';

    for (var profile in generator.profiles) {
      test('Profile: ${profile.name}', () async {
        final stopwatch = Stopwatch()..start();
        final output = generator.generate(profile, constraints);
        stopwatch.stop();

        // 1. Non-empty output
        expect(output.isNotEmpty, true, reason: 'Output should not be empty');

        // 2. Correct first-line format (n)
        final lines = output.trim().split('\n');
        expect(lines[0], '100000', reason: 'First line should be exactly n');

        // 3. Correct line count according to the problem format
        // Arrays format: line 1 = n, line 2 = array elements
        expect(lines.length, 2, reason: 'Should have exactly 2 lines');
        final elements = lines[1].trim().split(' ');
        expect(
          elements.length,
          100000,
          reason: 'Should have exactly n elements',
        );

        // 4. Completes under 500ms at n=100000
        expect(
          stopwatch.elapsedMilliseconds < 500,
          true,
          reason:
              'Generation took \${stopwatch.elapsedMilliseconds}ms, which is > 500ms',
        );

        // 5. Test against compiled C++
        final result = await engine.compileAndRun(
          cppCode: cppCode,
          stdinContent: output,
        );
        expect(
          result.success,
          true,
          reason: 'C++ execution failed: \${result.error}',
        );
        expect(result.output, 'Success: 100000');
      });
    }
  });
}
