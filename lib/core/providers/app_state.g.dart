// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$computedVerdictHash() => r'f31ec8ff8d3b84bf111e072f5bb0dc032ab30ae1';

/// Derived: computed verdict from scaling + brute force results.
///
/// Copied from [computedVerdict].
@ProviderFor(computedVerdict)
final computedVerdictProvider = AutoDisposeProvider<VerdictDetails>.internal(
  computedVerdict,
  name: r'computedVerdictProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$computedVerdictHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ComputedVerdictRef = AutoDisposeProviderRef<VerdictDetails>;
String _$computedComplexityHash() =>
    r'1e1a18a26cd2d70e44f83d9dcc2765a82a266720';

/// Derived: complexity fit from the SAFE scale results across all profiles.
///
/// Copied from [computedComplexity].
@ProviderFor(computedComplexity)
final computedComplexityProvider = AutoDisposeProvider<FitResult?>.internal(
  computedComplexity,
  name: r'computedComplexityProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$computedComplexityHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ComputedComplexityRef = AutoDisposeProviderRef<FitResult?>;
String _$codeInputHash() => r'b886e4508c36f1044b957e0dc7df52bd55f5bd5a';

/// See also [CodeInput].
@ProviderFor(CodeInput)
final codeInputProvider = NotifierProvider<CodeInput, String>.internal(
  CodeInput.new,
  name: r'codeInputProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$codeInputHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$CodeInput = Notifier<String>;
String _$constraintInputHash() => r'e01d5ecab687d7c2c78c1e51f80557653c42bbe5';

/// See also [ConstraintInput].
@ProviderFor(ConstraintInput)
final constraintInputProvider =
    NotifierProvider<ConstraintInput, String>.internal(
      ConstraintInput.new,
      name: r'constraintInputProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$constraintInputHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ConstraintInput = Notifier<String>;
String _$parsedConstraintsHash() => r'df57e6a56d5450ec146daa48b7837fb3e974a455';

/// See also [ParsedConstraints].
@ProviderFor(ParsedConstraints)
final parsedConstraintsProvider =
    AutoDisposeNotifierProvider<
      ParsedConstraints,
      Map<String, VariableInfo>
    >.internal(
      ParsedConstraints.new,
      name: r'parsedConstraintsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$parsedConstraintsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ParsedConstraints = AutoDisposeNotifier<Map<String, VariableInfo>>;
String _$selectedCategoriesHash() =>
    r'013190557df0d2d0e8519d69c810a2808c93a112';

/// See also [SelectedCategories].
@ProviderFor(SelectedCategories)
final selectedCategoriesProvider =
    AutoDisposeNotifierProvider<SelectedCategories, Set<String>>.internal(
      SelectedCategories.new,
      name: r'selectedCategoriesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$selectedCategoriesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SelectedCategories = AutoDisposeNotifier<Set<String>>;
String _$selectedProfilesHash() => r'9d6a530e98b4ebd1760f76eee037b6df92bc2e9b';

/// See also [SelectedProfiles].
@ProviderFor(SelectedProfiles)
final selectedProfilesProvider =
    AutoDisposeNotifierProvider<SelectedProfiles, Set<String>>.internal(
      SelectedProfiles.new,
      name: r'selectedProfilesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$selectedProfilesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SelectedProfiles = AutoDisposeNotifier<Set<String>>;
String _$executionStatusHash() => r'e9abe81216c3b5b5805e962de68eb33032d6a3c2';

/// See also [ExecutionStatus].
@ProviderFor(ExecutionStatus)
final executionStatusProvider =
    AutoDisposeNotifierProvider<ExecutionStatus, String>.internal(
      ExecutionStatus.new,
      name: r'executionStatusProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$executionStatusHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ExecutionStatus = AutoDisposeNotifier<String>;
String _$scanFindingsHash() => r'f42b665ef043e007f264c4bc7f43a8220b7d37f0';

/// See also [ScanFindings].
@ProviderFor(ScanFindings)
final scanFindingsProvider =
    AutoDisposeNotifierProvider<ScanFindings, List<ScanFinding>>.internal(
      ScanFindings.new,
      name: r'scanFindingsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$scanFindingsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ScanFindings = AutoDisposeNotifier<List<ScanFinding>>;
String _$timeLimitHash() => r'fad66785d48de19f115c7027456c2809cdb2535c';

/// Holds the time limit chosen by the user (in seconds). Default: 2.0s.
///
/// Copied from [TimeLimit].
@ProviderFor(TimeLimit)
final timeLimitProvider =
    AutoDisposeNotifierProvider<TimeLimit, double>.internal(
      TimeLimit.new,
      name: r'timeLimitProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$timeLimitHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$TimeLimit = AutoDisposeNotifier<double>;
String _$bruteCodeHash() => r'6a0dcbd000e3774ad36717cb9c7e58b7ac2b5c2a';

/// Holds the brute-force code entered by the user.
///
/// Copied from [BruteCode].
@ProviderFor(BruteCode)
final bruteCodeProvider = NotifierProvider<BruteCode, String>.internal(
  BruteCode.new,
  name: r'bruteCodeProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$bruteCodeHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$BruteCode = Notifier<String>;
String _$bruteForceEnabledHash() => r'5ff68a84650ba790b24998ad2b7f8f0068c02c03';

/// Whether brute-force comparison is enabled.
///
/// Copied from [BruteForceEnabled].
@ProviderFor(BruteForceEnabled)
final bruteForceEnabledProvider =
    AutoDisposeNotifierProvider<BruteForceEnabled, bool>.internal(
      BruteForceEnabled.new,
      name: r'bruteForceEnabledProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$bruteForceEnabledHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$BruteForceEnabled = AutoDisposeNotifier<bool>;
String _$runResultsHash() => r'0ab22f118aaaba3381a5db1ff382aa93442c6fd4';

/// The scaling profile results accumulated during a run.
/// Written to by the run orchestrator in EditorPanel.
///
/// Copied from [RunResults].
@ProviderFor(RunResults)
final runResultsProvider =
    AutoDisposeNotifierProvider<RunResults, List<ProfileResult>>.internal(
      RunResults.new,
      name: r'runResultsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$runResultsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$RunResults = AutoDisposeNotifier<List<ProfileResult>>;
String _$isRunningHash() => r'b6ce7c373c282056b5c2bbe928d47418a071011e';

/// Whether a stress test is currently running.
///
/// Copied from [IsRunning].
@ProviderFor(IsRunning)
final isRunningProvider = AutoDisposeNotifierProvider<IsRunning, bool>.internal(
  IsRunning.new,
  name: r'isRunningProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$isRunningHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$IsRunning = AutoDisposeNotifier<bool>;
String _$bruteForceResultStateHash() =>
    r'939250a988759974e964d13fafebd1aa961fef21';

/// Brute force mismatch results. Set after BruteForceComparator finishes.
///
/// Copied from [BruteForceResultState].
@ProviderFor(BruteForceResultState)
final bruteForceResultStateProvider =
    AutoDisposeNotifierProvider<
      BruteForceResultState,
      BruteForceResult?
    >.internal(
      BruteForceResultState.new,
      name: r'bruteForceResultStateProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$bruteForceResultStateHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$BruteForceResultState = AutoDisposeNotifier<BruteForceResult?>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
