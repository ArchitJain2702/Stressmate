import '../constraint_parser.dart';

class AdversarialProfile {
  final String name;
  final String description;

  const AdversarialProfile({
    required this.name,
    required this.description,
  });
}

abstract class AdversarialGenerator {
  final String categoryName;
  final List<AdversarialProfile> profiles;

  const AdversarialGenerator({
    required this.categoryName,
    required this.profiles,
  });

  /// Generates a complete standard input string for a single test case.
  /// Note: The caller handles prepending `t` if there are multiple test cases.
  String generate(AdversarialProfile profile, Map<String, VariableInfo> constraints);
}
