import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/models/scale_result.dart';
import 'package:stressmate/core/services/verdict_system.dart';

void main() {
  final system = VerdictSystem();

  test('keeps memory-limit results distinct from crashes', () {
    final result = system.computeVerdict(
      profileResults: [
        ProfileResult(
          profileName: 'memory',
          description: '',
          scaleResults: [
            ScaleResult(n: 100, timeMs: 2, verdict: Verdict.memoryLimit),
          ],
          worstVerdict: Verdict.memoryLimit,
        ),
      ],
      timeLimit: const Duration(seconds: 1),
    );
    expect(result.verdict, OverallVerdict.memoryLimit);
    expect(result.memoryLimitCount, 1);
  });

  test('propagates wrong-answer scale verdicts', () {
    final result = system.computeVerdict(
      profileResults: [
        ProfileResult(
          profileName: 'wrong answer',
          description: '',
          scaleResults: [
            ScaleResult(n: 5, timeMs: 1, verdict: Verdict.wrongAnswer),
          ],
          worstVerdict: Verdict.wrongAnswer,
        ),
      ],
      timeLimit: const Duration(seconds: 1),
    );
    expect(result.verdict, OverallVerdict.bug);
    expect(result.hasBugs, isTrue);
  });
}
