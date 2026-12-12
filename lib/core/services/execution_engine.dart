import 'dart:async';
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
      final compileResult = await Process.run('g++', [
        '-std=c++17',
        '-O2',
        cppFile.path,
        '-o',
        execFile.path,
      ]);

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
      bool didTimeout = false;
      bool outputExceeded = false;
      final stdout = StringBuffer();
      final stderr = StringBuffer();
      var stdoutBytes = 0;
      const maxOutputBytes = 1024 * 1024;
      final stdoutDone = Completer<void>();
      final stderrDone = Completer<void>();
      process.stdout
          .transform(const SystemEncoding().decoder)
          .listen(
            (chunk) {
              stdoutBytes += chunk.length;
              if (stdoutBytes > maxOutputBytes) {
                outputExceeded = true;
                process.kill();
              } else {
                stdout.write(chunk);
              }
            },
            onDone: stdoutDone.complete,
            onError: stdoutDone.completeError,
          );
      process.stderr
          .transform(const SystemEncoding().decoder)
          .listen(
            (chunk) {
              if (stderr.length < maxOutputBytes) stderr.write(chunk);
            },
            onDone: stderrDone.complete,
            onError: stderrDone.completeError,
          );
      process.stdin.write(stdinContent);
      await process.stdin.close();

      final timeoutTimer = Timer(const Duration(seconds: 10), () {
        didTimeout = true;
        process.kill();
      });
      final exitCode = await process.exitCode;
      timeoutTimer.cancel();
      await Future.wait([stdoutDone.future, stderrDone.future]);
      stopwatch.stop();

      if (didTimeout) {
        return ExecutionResult(
          success: false,
          output: '',
          error: 'Time Limit Exceeded (>10s)',
          timeMs: 10000,
        );
      }
      if (outputExceeded) {
        return ExecutionResult(
          success: false,
          output: stdout.toString(),
          error: 'Output Limit Exceeded (1 MB).',
          timeMs: stopwatch.elapsedMilliseconds,
        );
      }

      return ExecutionResult(
        success: exitCode == 0,
        output: stdout.toString(),
        error: exitCode == 0
            ? ''
            : 'Runtime Error (Exit Code: $exitCode)\n$stderr',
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
