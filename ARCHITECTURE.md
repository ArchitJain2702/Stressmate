# StressMate Architecture

StressMate is built using **Flutter** and **Riverpod** for state management. The project structure follows a service-oriented architecture, separating UI components from domain logic.

## Directory Layout

```
lib/
├── core/
│   ├── models/            # Data structures (ScaleResult, ProfileResult, Verdict)
│   ├── providers/         # Riverpod app_state.dart (state logic & binding)
│   └── services/          # Core domain logic
│       ├── generators/    # 17 Adversarial Generators
│       ├── constraint_parser.dart
│       ├── constraint_analyzer.dart
│       ├── static_scanner.dart
│       ├── scaling_runner.dart
│       ├── complexity_fitter.dart
│       ├── brute_force_comparator.dart
│       └── verdict_system.dart
├── screens/               # Main layout screen
└── widgets/               # UI Panels (Editor, Results, Diagnostics)
```

## Core Services

### 1. Adversarial Generators
Based on `AdversarialGenerator` and `AdversarialProfile`. Each generator handles a specific DSA category and produces inputs targeting common failure modes (e.g., worst-case hash collisions, unbalanced trees).

### 2. Execution Engine (`ScalingRunner`)
Takes the generated C++ code, compiles it using `g++`, and runs it against the generated inputs using `Process.run`. It uses a 1.5x wall-clock timeout and takes the median of 3 runs for stability. Temporary files are strictly cleaned up.

### 3. Analytics (`ComplexityFitter`, `BruteForceComparator`, `VerdictSystem`)
- **ComplexityFitter**: Pure Dart least-squares regression to fit execution times against $O(1)$ to $O(2^n)$.
- **BruteForceComparator**: Runs an optimized solution alongside a naive brute-force one, supplying random inputs and looking for mismatches.
- **VerdictSystem**: Aggregates `ScalingRunner` output into an overall system verdict (SAFE, RISKY, TLE, CRASH, BUG).

### 4. Demo Mode (Web)
Because Flutter Web cannot execute local subprocesses, `EditorPanel` traps `kIsWeb` environments and uses `_runDemoMode()` to supply predefined `ScaleResult`s for UI interaction purposes.
