import 'dart:io';
import 'package:path/path.dart' as p;
import 'dart:async';
import '../models/scale_result.dart';
import 'generators/base_generator.dart';
import 'constraint_parser.dart';

class ScalingRunner {
  final List<int> scalePoints = [
    100,
    500,
    1000,
    5000,
    10000,
    50000,
    100000,
    500000,
    1000000,
  ];

  // Compiles code and returns the temporary directory holding the executable.
  // Throws an exception if compilation fails.
  Future<Directory> compileCode(String cppCode) async {
    final tempDir = Directory.systemTemp.createTempSync('stressmate_exec_');
    final cppFile = File(p.join(tempDir.path, 'solution.cpp'));
    final execFile = File(p.join(tempDir.path, 'solution.out'));

    await cppFile.writeAsString(cppCode);

    final compileResult = await _runCompiler(cppFile.path, execFile.path);

    if (compileResult.exitCode != 0) {
      cleanup(tempDir);
      throw Exception('Compilation Error:\n${compileResult.stderr}');
    }

    // We don't need the cpp file anymore
    if (cppFile.existsSync()) {
      cppFile.deleteSync();
    }

    return tempDir;
  }

  void cleanup(Directory tempDir) {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  // Runs a specific generator profile across the scale points.
  // Yields ScaleResult incrementally.
  Stream<ScaleResult> runProfileScaling({
    required Directory execDir,
    required AdversarialGenerator generator,
    required AdversarialProfile profile,
    required Map<String, VariableInfo> constraints,
    required Duration timeLimit,
  }) async* {
    final execFile = File(p.join(execDir.path, 'solution.out'));
    if (!execFile.existsSync()) {
      yield ScaleResult(
        n: 0,
        timeMs: 0,
        verdict: Verdict.compilationError,
        errorMsg: 'Executable not found.',
      );
      return;
    }

    int maxN = constraints['n']?.maxVal ?? 100000;

    for (int n in scalePoints) {
      if (n > maxN) {
        break; // Stop if we exceed constraints
      }

      // Generate input for this n
      final Map<String, VariableInfo> localConstraints = Map.from(constraints);
      localConstraints['n'] = VariableInfo(name: 'n', minVal: 1, maxVal: n);

      final input = generator.generate(profile, localConstraints);

      // Run the process 3 times and take median time
      List<int> runTimes = [];
      bool stoppedEarly = false;
      ScaleResult? earlyResult;

      for (int run = 0; run < 3; run++) {
        final stopwatch = Stopwatch()..start();
        final process = await Process.start(execFile.path, []);
        process.stdin.write(input);
        await process.stdin.close();

        bool didTimeout = false;
        bool exceededOutput = false;
        final output = StringBuffer();
        final stderr = StringBuffer();
        var outputBytes = 0;
        const outputLimit = 1024 * 1024;
        final stdoutDone = Completer<void>();
        final stderrDone = Completer<void>();
        process.stdout
            .transform(const SystemEncoding().decoder)
            .listen(
              (chunk) {
                outputBytes += chunk.length;
                if (outputBytes > outputLimit) {
                  exceededOutput = true;
                  process.kill();
                } else {
                  output.write(chunk);
                }
              },
              onDone: stdoutDone.complete,
              onError: stdoutDone.completeError,
            );
        process.stderr
            .transform(const SystemEncoding().decoder)
            .listen(
              (chunk) {
                if (stderr.length < outputLimit) stderr.write(chunk);
              },
              onDone: stderrDone.complete,
              onError: stderrDone.completeError,
            );
        final timeoutTimer = Timer(timeLimit * 1.5, () {
          didTimeout = true;
          process.kill();
        });
        final exitCode = await process.exitCode;
        timeoutTimer.cancel();
        await Future.wait([stdoutDone.future, stderrDone.future]);

        stopwatch.stop();

        if (didTimeout) {
          earlyResult = ScaleResult(
            n: n,
            timeMs: (timeLimit.inMilliseconds * 1.5).round(),
            verdict: Verdict.tle,
            errorMsg: 'Time Limit Exceeded (>${timeLimit.inSeconds}s)',
            breakingInput: input,
          );
          stoppedEarly = true;
          break;
        }

        if (exceededOutput) {
          earlyResult = ScaleResult(
            n: n,
            timeMs: stopwatch.elapsedMilliseconds,
            verdict: Verdict.crash,
            errorMsg: 'Output Limit Exceeded (1 MB).',
            breakingInput: input,
          );
          stoppedEarly = true;
          break;
        }

        if (exitCode != 0) {
          earlyResult = ScaleResult(
            n: n,
            timeMs: stopwatch.elapsedMilliseconds,
            verdict: Verdict.crash,
            errorMsg: 'Runtime Error (Exit Code: $exitCode)\n$stderr',
            breakingInput: input,
          );
          stoppedEarly = true;
          break;
        }

        // Add to runtimes
        runTimes.add(stopwatch.elapsedMilliseconds);

        // If it was already way over the time limit (but didn't hit 1.5x hard timeout), we can treat it as TLE
        if (stopwatch.elapsedMilliseconds > timeLimit.inMilliseconds) {
          earlyResult = ScaleResult(
            n: n,
            timeMs: stopwatch.elapsedMilliseconds,
            verdict: Verdict.tle,
            errorMsg: 'Time Limit Exceeded',
            breakingInput: input,
          );
          stoppedEarly = true;
          break;
        }
      }

      if (stoppedEarly && earlyResult != null) {
        yield earlyResult;
        return; // Stop this profile on first break
      }

      // Calculate median
      runTimes.sort();
      int medianTime = runTimes[1];

      if (medianTime >= timeLimit.inMilliseconds) {
        yield ScaleResult(
          n: n,
          timeMs: medianTime,
          verdict: Verdict.tle,
          errorMsg: 'Time Limit Exceeded',
          breakingInput: input,
        );
        return; // Stop this profile
      } else {
        yield ScaleResult(n: n, timeMs: medianTime, verdict: Verdict.safe);
      }
    }
  }

  Future<ProcessResult> _runCompiler(String cppPath, String outputPath) async {
    final process = await Process.start('g++', [
      '-std=c++17',
      '-O2',
      cppPath,
      '-o',
      outputPath,
    ]);
    final stdout = process.stdout
        .transform(const SystemEncoding().decoder)
        .join();
    final stderr = process.stderr
        .transform(const SystemEncoding().decoder)
        .join();
    final timer = Timer(const Duration(seconds: 30), process.kill);
    final exitCode = await process.exitCode;
    final timedOut = !timer.isActive;
    timer.cancel();
    final streams = await Future.wait([stdout, stderr]);
    if (timedOut) throw Exception('Compilation timed out after 30 seconds.');
    return ProcessResult(process.pid, exitCode, streams[0], streams[1]);
  }
}
