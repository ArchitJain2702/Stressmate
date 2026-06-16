import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';
import '../models/scale_result.dart';
import 'constraint_parser.dart';

class Mismatch {
  final String input;
  final String outputA; // optimized
  final String outputB; // brute force
  final int roundNumber;

  const Mismatch({
    required this.input,
    required this.outputA,
    required this.outputB,
    required this.roundNumber,
  });
}

class BruteForceResult {
  final List<Mismatch> mismatches;
  final int roundsCompleted;
  final Verdict verdict; // wrongAnswer if any mismatch, safe otherwise

  const BruteForceResult({
    required this.mismatches,
    required this.roundsCompleted,
    required this.verdict,
  });

  bool get hasMismatches => mismatches.isNotEmpty;
}

class BruteForceComparator {
  static const int _maxRounds = 1000;
  static const int _maxMismatches = 5;
  static const int _smallN = 500; // cap n for brute force
  static const int _smallT = 10;  // cap t for brute force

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
    final bruteDir = await _compile(bruteCode, 'brute');
    return {'opt': optDir, 'brute': bruteDir};
  }

  Future<Directory> _compile(String code, String tag) async {
    final dir = Directory.systemTemp.createTempSync('stressmate_bf_${tag}_');
    final cppFile = File(p.join(dir.path, 'solution.cpp'));
    final execFile = File(p.join(dir.path, 'solution.out'));
    await cppFile.writeAsString(code);

    final result = await Process.run(
      'g++',
      ['-std=c++17', '-O2', cppFile.path, '-o', execFile.path],
    );

    if (result.exitCode != 0) {
      cleanup(dir);
      throw Exception('Compilation Error ($tag):\n${result.stderr}');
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
    void Function(int round, int total)? onProgress,
  }) async {
    final mismatches = <Mismatch>[];
    int roundsDone = 0;

    final maxN = min(constraints['n']?.maxVal ?? 100, _smallN);
    final maxT = min(constraints['t']?.maxVal ?? 1, _smallT);

    final optExec = File(p.join(optDir.path, 'solution.out'));
    final bruteExec = File(p.join(bruteDir.path, 'solution.out'));

    for (int round = 0; round < _maxRounds; round++) {
      onProgress?.call(round, _maxRounds);

      // Every 10th round is degenerate (n=1 or n=2 or all-same)
      final isDegenerate = round % 10 == 0;

      final n = isDegenerate
          ? (round % 20 == 0 ? 1 : 2)
          : (_rng.nextInt(maxN) + 1);
      final t = min(maxT, _rng.nextInt(maxT) + 1);

      final input = inputGenerator(n, t, isDegenerate);

      final outA = await _run(optExec, input);
      final outB = await _run(bruteExec, input);

      roundsDone = round + 1;

      // Normalize: trim each line, remove trailing empty lines
      final normA = _normalize(outA);
      final normB = _normalize(outB);

      if (normA != normB) {
        mismatches.add(Mismatch(
          input: input,
          outputA: outA,
          outputB: outB,
          roundNumber: round + 1,
        ));
        if (mismatches.length >= _maxMismatches) break;
      }
    }

    return BruteForceResult(
      mismatches: mismatches,
      roundsCompleted: roundsDone,
      verdict: mismatches.isEmpty ? Verdict.safe : Verdict.wrongAnswer,
    );
  }

  Future<String> _run(File exec, String input) async {
    try {
      final process = await Process.start(exec.path, []);
      process.stdin.write(input);
      await process.stdin.close();

      final outputFuture = process.stdout
          .transform(const SystemEncoding().decoder)
          .join();

      // 5 second hard timeout per run
      bool timedOut = false;
      await Future.any([
        process.exitCode,
        Future.delayed(const Duration(seconds: 5), () {
          timedOut = true;
          process.kill();
        }),
      ]);

      if (timedOut) return '<TLE>';
      return await outputFuture;
    } catch (e) {
      return '<ERROR: $e>';
    }
  }

  String _normalize(String output) {
    return output
        .split('\n')
        .map((line) => line.trimRight())
        .where((line) => line.isNotEmpty)
        .join('\n');
  }
}
