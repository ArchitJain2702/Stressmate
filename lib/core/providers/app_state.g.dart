// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$computedVerdictHash() => r'2eb23e2f8000d923fdb3427d2692a9f1df34ab82';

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
String _$codeInputHash() => r'6dfc70a93a6b45846a0b0fb74753de655a39429b';

/// See also [CodeInput].
@ProviderFor(CodeInput)
final codeInputProvider =
    AutoDisposeNotifierProvider<CodeInput, String>.internal(
      CodeInput.new,
      name: r'codeInputProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$codeInputHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$CodeInput = AutoDisposeNotifier<String>;
String _$constraintInputHash() => r'7c5c26aad349366a2bb610202e040702bb74414f';

/// See also [ConstraintInput].
@ProviderFor(ConstraintInput)
final constraintInputProvider =
    AutoDisposeNotifierProvider<ConstraintInput, String>.internal(
      ConstraintInput.new,
      name: r'constraintInputProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$constraintInputHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ConstraintInput = AutoDisposeNotifier<String>;
String _$parsedConstraintsHash() => r'8adea97bde68b2e9b142aa3511b0665c3294c860';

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
String _$timeLimitSecondsHash() => r'99603e496f6377a83f4f1043422dc8631a1ed6e2';

/// Holds the time limit chosen by the user (in seconds). Default: 2s.
///
/// Copied from [TimeLimitSeconds].
@ProviderFor(TimeLimitSeconds)
final timeLimitSecondsProvider =
    AutoDisposeNotifierProvider<TimeLimitSeconds, int>.internal(
      TimeLimitSeconds.new,
      name: r'timeLimitSecondsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$timeLimitSecondsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$TimeLimitSeconds = AutoDisposeNotifier<int>;
String _$bruteCodeHash() => r'c7358de581c88461fb24fa9436bf4eee5681ec82';

/// Holds the brute-force code entered by the user.
///
/// Copied from [BruteCode].
@ProviderFor(BruteCode)
final bruteCodeProvider =
    AutoDisposeNotifierProvider<BruteCode, String>.internal(
      BruteCode.new,
      name: r'bruteCodeProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$bruteCodeHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$BruteCode = AutoDisposeNotifier<String>;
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
