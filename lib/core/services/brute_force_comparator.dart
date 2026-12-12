import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import '../models/scale_result.dart';
import '../models/brute_force_result.dart';
import 'constraint_parser.dart';

class BruteForceComparator {
  BruteForceComparator({this.maxRounds = 1000});

  final int maxRounds;
  static const int _maxMismatches = 5;
  static const int _smallN = 50;
  static const int _smallT = 5;

  final _rng = Random(42);

  /// Compile both solutions. Returns a map with 'opt' and 'brute' directories.
  /// Throws if either compilation fails.
  Future<Map<String, Directory>> compileBoth(
    String optimizedCode,
    String bruteCode,
  ) async {
    if (kIsWeb) {
      throw Exception('Subprocess execution is not supported on the Web.');
    }
    final optDir = await _compile(optimizedCode, 'opt');
    try {
      final bruteDir = await _compile(bruteCode, 'brute');
      return {'opt': optDir, 'brute': bruteDir};
    } on Exception {
      cleanup(optDir);
      rethrow;
    }
  }

  Future<Directory> _compile(String code, String tag) async {
    final dir = Directory.systemTemp.createTempSync('stressmate_bf_${tag}_');
    final cppFile = File(p.join(dir.path, 'solution.cpp'));
    final execFile = File(p.join(dir.path, 'solution.out'));
    await cppFile.writeAsString(code);

    final process = await Process.start('g++', [
      '-std=c++17',
      '-O2',
      cppFile.path,
      '-o',
      execFile.path,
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
    if (timedOut) {
      cleanup(dir);
      throw Exception('Compilation timed out after 30 seconds ($tag).');
    }

    if (exitCode != 0) {
      cleanup(dir);
      throw Exception('Compilation Error ($tag):\n${streams[1]}');
    }
    if (cppFile.existsSync()) cppFile.deleteSync();
    return dir;
  }

  void cleanup(Directory dir) {
    if (dir.existsSync()) {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// Run the comparison loop.
  /// [inputGenerator] is a function that returns a random input string given (n, t).
  Future<BruteForceResult> compare({
    required Directory optDir,
    required Directory bruteDir,
    required Map<String, VariableInfo> constraints,
    required String Function(int n, int t, bool degenerate) inputGenerator,
    Duration timeLimit = const Duration(seconds: 5),
    void Function(int round, int total)? onProgress,
  }) async {
    final mismatches = <Mismatch>[];
    String? errorMessage;
    var errorVerdict = Verdict.crash;
    int roundsDone = 0;

    final maxN = min(constraints['n']?.maxVal ?? 100, _smallN);
    final maxT = min(constraints['t']?.maxVal ?? 1, _smallT);

    final optExec = File(p.join(optDir.path, 'solution.out'));
    final bruteExec = File(p.join(bruteDir.path, 'solution.out'));

    for (int round = 0; round < maxRounds; round++) {
      onProgress?.call(round, maxRounds);

      // Every 10th round is degenerate (n=1 or n=2 or all-same)
      final isDegenerate = round % 10 == 0;

      final n = isDegenerate
          ? (round % 20 == 0 ? 1 : 2)
          : (_rng.nextInt(maxN) + 1);
      final t = min(maxT, _rng.nextInt(maxT) + 1);

      final input = inputGenerator(n, t, isDegenerate);

      final outA = await _run(optExec, input, timeLimit);
      final outB = await _run(bruteExec, input, timeLimit);

      roundsDone = round + 1;

      // Normalize: trim each line, remove trailing empty lines
      final normA = _normalize(outA);
      final normB = _normalize(outB);

      if (outA.startsWith('<TLE>') || outB.startsWith('<TLE>')) {
        errorMessage =
            'A solution exceeded the brute-force time limit in round ${round + 1}.';
        errorVerdict = Verdict.tle;
        break;
      }
      if (outA.startsWith('<ERROR') ||
          outB.startsWith('<ERROR') ||
          outA == '<OUTPUT_LIMIT>' ||
          outB == '<OUTPUT_LIMIT>') {
        errorMessage =
            'A solution failed during brute-force comparison in round ${round + 1}.';
        errorVerdict = Verdict.crash;
        break;
      }

      if (normA != normB) {
        mismatches.add(
          Mismatch(
            input: input,
            outputA: outA,
            outputB: outB,
            roundNumber: round + 1,
          ),
        );
        if (mismatches.length >= _maxMismatches) break;
      }
    }

    return BruteForceResult(
      mismatches: mismatches,
      roundsCompleted: roundsDone,
      verdict: errorMessage != null
          ? errorVerdict
          : mismatches.isEmpty
          ? Verdict.safe
          : Verdict.wrongAnswer,
      errorMessage: errorMessage,
    );
  }

  Future<String> _run(File exec, String input, Duration timeLimit) async {
    try {
      final process = await Process.start(exec.path, []);
      final stdout = StringBuffer();
      final stderr = StringBuffer();
      var stdoutLength = 0;
      var outputLimit = false;
      const maxOutputBytes = 128 * 1024;
      final stdoutDone = Completer<void>();
      final stderrDone = Completer<void>();
      process.stdout
          .transform(const SystemEncoding().decoder)
          .listen(
            (chunk) {
              stdoutLength += chunk.length;
              if (stdoutLength > maxOutputBytes) {
                outputLimit = true;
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
      process.stdin.write(input);
      await process.stdin.close();

      bool timedOut = false;
      final timeout = Timer(timeLimit, () {
        timedOut = true;
        process.kill();
      });
      final exitCode = await process.exitCode;
      timeout.cancel();
      await Future.wait([stdoutDone.future, stderrDone.future]);

      if (timedOut) return '<TLE>';
      if (outputLimit) return '<OUTPUT_LIMIT>';
      if (exitCode != 0) return '<ERROR $exitCode>\n$stderr';
      return stdout.toString();
    } catch (e) {
      return '<ERROR: $e>';
    }
  }

  String _normalize(String output) {
    return output
        .trim()
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .join(' ');
  }
}
