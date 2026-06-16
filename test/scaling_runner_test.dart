import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/scaling_runner.dart';
import 'package:stressmate/core/services/generators/base_generator.dart';
import 'package:stressmate/core/services/constraint_parser.dart';
import 'package:stressmate/core/models/scale_result.dart';
import 'dart:io';

class MockGenerator extends AdversarialGenerator {
  MockGenerator() : super(categoryName: 'Mock', profiles: [AdversarialProfile(name: 'MockProfile', description: 'desc')]);

  @override
  String generate(AdversarialProfile profile, Map<String, VariableInfo> constraints) {
    int n = constraints['n']?.maxVal ?? 100;
    return '${n}\n';
  }
}

void main() {
  group('ScalingRunner Tests', () {
    final runner = ScalingRunner();

    test('Runs multiple scaling points successfully', () async {
      // C++ program that just reads n and exits
      const cppCode = '''
#include <iostream>
using namespace std;
int main() {
  int n;
  if (cin >> n) {
    // success
  }
  return 0;
}
''';

      final dir = await runner.compileCode(cppCode);
      expect(dir.existsSync(), isTrue);

      final generator = MockGenerator();
      final profile = generator.profiles.first;
      final constraints = {
        'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 5000), // Cap at 5000
      };

      final stream = runner.runProfileScaling(
        execDir: dir,
        generator: generator,
        profile: profile,
        constraints: constraints,
        timeLimit: const Duration(seconds: 2),
      );

      final results = await stream.toList();
      
      // Expected scale points: 100, 500, 1000, 5000 (stopped here due to maxVal)
      expect(results.length, 4);
      expect(results[0].n, 100);
      expect(results[1].n, 500);
      expect(results[2].n, 1000);
      expect(results[3].n, 5000);

      for (var res in results) {
        expect(res.verdict, Verdict.safe);
      }

      runner.cleanup(dir);
      expect(dir.existsSync(), isFalse);
    });

    test('Detects infinite loop (TLE)', () async {
      const cppCode = '''
#include <iostream>
using namespace std;
int main() {
  int n;
  if (cin >> n) {
    if (n >= 1000) {
      volatile int x = 0;
      while(true) { x++; } // Infinite loop for n >= 1000
    }
  }
  return 0;
}
''';

      final dir = await runner.compileCode(cppCode);
      
      final generator = MockGenerator();
      final profile = generator.profiles.first;
      final constraints = {
        'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 10000),
      };

      final stream = runner.runProfileScaling(
        execDir: dir,
        generator: generator,
        profile: profile,
        constraints: constraints,
        // Short time limit for quick testing
        timeLimit: const Duration(milliseconds: 200),
      );

      final results = await stream.toList();
      print('TLE test results: \${results.map((r) => "n=\${r.n} verdict=\${r.verdict} err=\${r.errorMsg}").toList()}');
      
      // Should stop at n=1000
      expect(results.length, 3);
      expect(results[0].n, 100);
      expect(results[0].verdict, Verdict.safe);
      expect(results[1].n, 500);
      expect(results[1].verdict, Verdict.safe);
      expect(results[2].n, 1000);
      expect(results[2].verdict, Verdict.tle);

      runner.cleanup(dir);
    });
    
    test('Detects crash', () async {
      const cppCode = '''
#include <iostream>
#include <cstdlib>
using namespace std;
int main() {
  int n;
  if (cin >> n) {
    if (n >= 500) {
      abort(); // Explicit crash
    }
  }
  return 0;
}
''';

      final dir = await runner.compileCode(cppCode);
      
      final generator = MockGenerator();
      final profile = generator.profiles.first;
      final constraints = {
        'n': const VariableInfo(name: 'n', minVal: 1, maxVal: 10000),
      };

      final stream = runner.runProfileScaling(
        execDir: dir,
        generator: generator,
        profile: profile,
        constraints: constraints,
        timeLimit: const Duration(seconds: 1),
      );

      final results = await stream.toList();
      print('Crash test results: \${results.map((r) => "n=\${r.n} verdict=\${r.verdict} err=\${r.errorMsg}").toList()}');
      
      // Should stop at n=500
      expect(results.length, 2);
      expect(results[0].n, 100);
      expect(results[0].verdict, Verdict.safe);
      expect(results[1].n, 500);
      expect(results[1].verdict, Verdict.crash);

      runner.cleanup(dir);
    });
  });
}
