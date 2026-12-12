import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/generators/graphs_weighted_generator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/services/execution_engine.dart';

void main() {
  group('GraphsWeightedGenerator Tests', () {
    final generator = GraphsWeightedGenerator();
    final constraints = {
      'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 100000),
    };
    final engine = MinimalExecutionEngine();

    const cppCode = '''
#include <iostream>
using namespace std;
int main() {
  int n, m;
  if (!(cin >> n >> m)) return 0;
  for(int i=0; i<m; i++) {
    int u, v;
    long long w;
    cin >> u >> v >> w;
  }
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
        final firstLine = lines[0].trim().split(' ');
        expect(firstLine.length, 2, reason: 'First line should have n and m');

        int expectedM = int.parse(firstLine[1]);

        expect(
          lines.length - 1,
          expectedM,
          reason: 'Should have exactly m lines of edges',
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
