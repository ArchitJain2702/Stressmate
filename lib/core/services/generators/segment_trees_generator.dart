import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class SegmentTreesGenerator extends AdversarialGenerator {
  SegmentTreesGenerator()
    : super(
        categoryName: 'Segment Trees',
        profiles: [
          AdversarialProfile(
            name: 'All Updates Then All Queries',
            description: 'Tests lazy push-down on query path.',
          ),
          AdversarialProfile(
            name: 'Alternating Update-Query',
            description: 'Each query must reflect all prior updates.',
          ),
          AdversarialProfile(
            name: 'Full Range Update Then Points',
            description: 'Tests additive lazy tag accumulation.',
          ),
          AdversarialProfile(
            name: 'All Point Queries',
            description: 'Tests over-engineering detection (BIT is faster).',
          ),
          AdversarialProfile(
            name: 'XOR Range Queries',
            description: 'Tests XOR BIT application.',
          ),
          AdversarialProfile(
            name: 'Range Assignment',
            description: 'Assignment lazy OVERRIDES prior tags.',
          ),
          AdversarialProfile(
            name: 'Prefix Max Queries',
            description: 'Segment tree handles range max. BIT cannot.',
          ),
          AdversarialProfile(
            name: 'Sparse Updates Dense Queries',
            description: 'Tests query/update ratio awareness.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 100000;
    n = min(n, 50000); // Cap for segment trees to avoid huge output
    final buffer = StringBuffer();
    final rng = Random(42);

    // First two lines: n and array values
    buffer.writeln('$n');
    buffer.writeln(List.generate(n, (_) => rng.nextInt(100) + 1).join(' '));

    switch (profile.name) {
      case 'All Updates Then All Queries':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 1; i <= n; i++) {
          buffer.writeln('1 $i $i');
        }
        for (int i = 1; i <= n; i++) {
          buffer.writeln('2 1 $n');
        }
        break;

      case 'Alternating Update-Query':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 0; i < n; i++) {
          buffer.writeln('1 ${rng.nextInt(n) + 1} ${rng.nextInt(100)}');
          int l = rng.nextInt(n) + 1;
          int r = rng.nextInt(n) + 1;
          if (l > r) {
            int t = l;
            l = r;
            r = t;
          }
          buffer.writeln('2 $l $r');
        }
        break;

      case 'Full Range Update Then Points':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 0; i < n; i++) {
          buffer.writeln('1 1 $n 1');
        }
        for (int i = 1; i <= n; i++) {
          buffer.writeln('2 $i $i');
        }
        break;

      case 'All Point Queries':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 1; i <= n; i++) {
          buffer.writeln('1 $i ${rng.nextInt(100)}');
        }
        for (int i = 1; i <= n; i++) {
          buffer.writeln('2 $i $i');
        }
        break;

      case 'XOR Range Queries':
        int q = n;
        buffer.writeln('$q');
        for (int i = 0; i < n ~/ 2; i++) {
          buffer.writeln('1 ${rng.nextInt(n) + 1} ${rng.nextInt(100)}');
          int l = rng.nextInt(n) + 1;
          int r = rng.nextInt(n) + 1;
          if (l > r) {
            int t = l;
            l = r;
            r = t;
          }
          buffer.writeln('2 $l $r');
        }
        break;

      case 'Range Assignment':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 0; i < n; i++) {
          int l = rng.nextInt(n) + 1;
          int r = rng.nextInt(n) + 1;
          if (l > r) {
            int t = l;
            l = r;
            r = t;
          }
          buffer.writeln('3 $l $r ${rng.nextInt(100)}');
        }
        for (int i = 1; i <= n; i++) {
          buffer.writeln('2 $i $i');
        }
        break;

      case 'Prefix Max Queries':
        int q = 2 * n;
        buffer.writeln('$q');
        for (int i = 0; i < n; i++) {
          buffer.writeln('1 ${rng.nextInt(n) + 1} ${rng.nextInt(100)}');
        }
        for (int i = 0; i < n; i++) {
          buffer.writeln('2 1 ${rng.nextInt(n) + 1}');
        }
        break;

      case 'Sparse Updates Dense Queries':
        int numUpdates = n ~/ 10;
        int numQueries = n;
        int q = numUpdates + numQueries;
        buffer.writeln('$q');
        for (int i = 0; i < numUpdates; i++) {
          buffer.writeln('1 ${rng.nextInt(n) + 1} ${rng.nextInt(100)}');
        }
        for (int i = 0; i < numQueries; i++) {
          buffer.writeln('2 1 $n');
        }
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
