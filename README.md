# StressMate

StressMate is a production-quality cross-platform (macOS and Web) Flutter application designed to stress-test competitive programming (C++) solutions. It generates adversarial inputs, fits complexity curves, statically analyzes code, and compares solutions against brute-force implementations.

## Features

- **Adversarial Input Generator**: Over 130 profiles covering 17 DSA categories (Graphs, Trees, Strings, DP, Segment Trees, etc.).
- **Execution Engine**: Runs C++ solutions at 9 scale points (from $N=100$ up to $N=1,000,000$), detecting Time Limit Exceeded (TLE) and Runtime Errors (Crashes).
- **Brute Force Comparator**: Compares your optimized solution against a simpler brute-force implementation to detect logic bugs.
- **Complexity Curve Fitter**: Uses least-squares regression to fit your code's timing data against 10 common time complexities (e.g., $O(n)$, $O(n \log n)$, $O(n^2)$).
- **Static Code Scanner**: Analyzes your code against common C++ competitive programming anti-patterns and performance bottlenecks (e.g., passing large objects by value, using `endl` instead of `\n`).

## Getting Started

### Prerequisites

- Flutter SDK (stable channel)
- A local C++ compiler (`g++`) for native execution on macOS/Linux.

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/stressmate.git
   cd stressmate
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Generate Riverpod state management code:
   ```bash
   dart run build_runner build -d
   ```

### Running the App

To run the native macOS application (requires `g++` on your system):
```bash
flutter run -d macos
```

To run the Web version (operates in **Demo Mode** since browsers cannot spawn subprocesses):
```bash
flutter run -d chrome
```

## Architecture

See [ARCHITECTURE.md](ARCHITECTURE.md) for a deep dive into the application's structure.

## Generators

See [GENERATORS.md](GENERATORS.md) for details on the 17 supported DSA categories and their adversarial profiles.

## Contributing

Contributions, issues, and feature requests are welcome!

## License

MIT License
