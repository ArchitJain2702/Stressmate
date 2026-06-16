import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';

class ExecutionResult {
  final bool success;
  final String output;
  final String error;
  final int timeMs;

  ExecutionResult({
    required this.success,
    required this.output,
    required this.error,
    required this.timeMs,
  });
}

class MinimalExecutionEngine {
  Future<ExecutionResult> compileAndRun({
    required String cppCode,
    required String stdinContent,
  }) async {
    if (kIsWeb) {
      return ExecutionResult(
        success: false,
        output: '',
        error: 'Cannot execute subprocess on Web.',
        timeMs: 0,
      );
    }

    final tempDir = Directory.systemTemp.createTempSync('stressmate_');
    final cppFile = File(p.join(tempDir.path, 'solution.cpp'));
    final execFile = File(p.join(tempDir.path, 'solution.out'));

    try {
      await cppFile.writeAsString(cppCode);

      // Compile
      final compileResult = await Process.run(
        'g++',
        ['-std=c++17', '-O2', cppFile.path, '-o', execFile.path],
      );

      if (compileResult.exitCode != 0) {
        return ExecutionResult(
          success: false,
          output: '',
          error: 'Compilation Error:\n${compileResult.stderr}',
          timeMs: 0,
        );
      }

      // Run
      final stopwatch = Stopwatch()..start();
      
      final process = await Process.start(execFile.path, []);
      process.stdin.write(stdinContent);
      await process.stdin.close();

      // Implement timeout logic
      bool didTimeout = false;
      final timeoutFuture = Future.delayed(const Duration(seconds: 3), () {
        didTimeout = true;
        process.kill();
      });

      final stdoutFuture = process.stdout.transform(const SystemEncoding().decoder).join();
      final stderrFuture = process.stderr.transform(const SystemEncoding().decoder).join();

      final exitCode = await Future.any([
        process.exitCode,
        timeoutFuture.then((_) => -1),
      ]);
      
      stopwatch.stop();

      if (didTimeout) {
        return ExecutionResult(
          success: false,
          output: '',
          error: 'Time Limit Exceeded (>3s)',
          timeMs: 3000,
        );
      }

      final stdoutString = await stdoutFuture;
      final stderrString = await stderrFuture;

      return ExecutionResult(
        success: exitCode == 0,
        output: stdoutString,
        error: exitCode == 0 ? '' : 'Runtime Error (Exit Code: $exitCode)\n$stderrString',
        timeMs: stopwatch.elapsedMilliseconds,
      );
    } catch (e) {
      return ExecutionResult(
        success: false,
        output: '',
        error: 'Execution failed: $e',
        timeMs: 0,
      );
    } finally {
      // Cleanup temp files explicitly
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    }
  }
}
