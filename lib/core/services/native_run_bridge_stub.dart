import '../models/scale_result.dart';
import '../models/brute_force_result.dart';
import 'constraint_parser.dart';

class NativeRunOutput {
  final List<ProfileResult> profiles;
  final BruteForceResult? bruteForceResult;
  const NativeRunOutput(this.profiles, this.bruteForceResult);
}

class NativeRunBridge {
  Future<NativeRunOutput> run({
    required String code,
    required Map<String, VariableInfo> constraints,
    required Set<String> categories,
    required Set<String> selectedProfiles,
    required double timeLimitSeconds,
    required bool bruteEnabled,
    required String bruteCode,
    required void Function(String status) onStatus,
  }) => throw UnsupportedError(
    'Native C++ execution is unavailable on this platform.',
  );
}
