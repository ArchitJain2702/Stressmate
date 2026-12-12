import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class GeometryGenerator extends AdversarialGenerator {
  GeometryGenerator()
    : super(
        categoryName: 'Geometry',
        profiles: [
          AdversarialProfile(
            name: 'All Collinear',
            description:
                'Algorithms counting collinear as hull vertices over-count.',
          ),
          AdversarialProfile(
            name: 'All on Circle (Hull Stress)',
            description: 'Max hull size=n. O(n^2) Jarvis TLEs.',
          ),
          AdversarialProfile(
            name: 'Duplicate Points',
            description:
                'Tests degenerate: no division by zero, no empty hull.',
          ),
          AdversarialProfile(
            name: 'Boundary Overflow Test',
            description:
                'Cross product x1*y2-x2*y1 exceeds double. Use __int128.',
          ),
          AdversarialProfile(
            name: 'Random Large Coords',
            description: 'Average case geometry performance.',
          ),
          AdversarialProfile(
            name: 'Clustered Points',
            description: 'Closest pair distance~0. Tests precision handling.',
          ),
          AdversarialProfile(
            name: 'Line Intersection Stress',
            description: 'Naive O(h*v). Sweep line O((n+k)log n).',
          ),
          AdversarialProfile(
            name: 'Point in Polygon Boundary',
            description: 'Ray casting has edge cases exactly on boundary.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 100000;
    final buffer = StringBuffer();
    final rng = Random(42);

    switch (profile.name) {
      case 'All Collinear':
        buffer.writeln('$n');
        for (int i = 1; i <= n; i++) buffer.writeln('$i $i');
        break;

      case 'All on Circle (Hull Stress)':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          double angle = 2 * pi * i / n;
          int x = (1000000 * cos(angle)).round();
          int y = (1000000 * sin(angle)).round();
          buffer.writeln('$x $y');
        }
        break;

      case 'Duplicate Points':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) buffer.writeln('42 42');
        break;

      case 'Boundary Overflow Test':
        buffer.writeln('$n');
        List<String> pts = [
          '1000000000 1000000000',
          '-1000000000 1000000000',
          '1000000000 -1000000000',
          '-1000000000 -1000000000',
        ];
        for (int i = 0; i < n; i++) {
          buffer.writeln(pts[i % 4]);
        }
        break;

      case 'Random Large Coords':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          // [-10^9, 10^9]
          int x = rng.nextInt(2000000000) - 1000000000;
          int y = rng.nextInt(2000000000) - 1000000000;
          buffer.writeln('$x $y');
        }
        break;

      case 'Clustered Points':
        buffer.writeln('$n');
        int numClusters = max(1, n ~/ 5);
        List<List<int>> centers = List.generate(
          numClusters,
          (_) => [rng.nextInt(201) - 100, rng.nextInt(201) - 100],
        );
        for (int i = 0; i < n; i++) {
          var c = centers[i % numClusters];
          // Points within radius 1
          double dx = rng.nextDouble() * 2 - 1;
          double dy = rng.nextDouble() * 2 - 1;
          buffer.writeln('${(c[0] + dx).round()} ${(c[1] + dy).round()}');
        }
        break;

      case 'Line Intersection Stress':
        int h = n ~/ 2;
        int v = n - h;
        buffer.writeln('$h $v');
        for (int i = 0; i < h; i++) {
          buffer.writeln('0 $i ${n} $i');
        }
        for (int i = 0; i < v; i++) {
          buffer.writeln('$i 0 $i ${n}');
        }
        break;

      case 'Point in Polygon Boundary':
        // Regular n-gon
        int pts = min(n ~/ 2, 1000);
        buffer.writeln('$pts');
        for (int i = 0; i < pts; i++) {
          double angle = 2 * pi * i / pts;
          int x = (1000000 * cos(angle)).round();
          int y = (1000000 * sin(angle)).round();
          buffer.writeln('$x $y');
        }
        // query points
        int q = n - pts;
        buffer.writeln('$q');
        for (int i = 0; i < q; i++) {
          if (rng.nextBool()) {
            // on boundary: midpoint of edge
            int idx = rng.nextInt(pts);
            int idx2 = (idx + 1) % pts;
            double a1 = 2 * pi * idx / pts;
            double a2 = 2 * pi * idx2 / pts;
            int x1 = (1000000 * cos(a1)).round();
            int y1 = (1000000 * sin(a1)).round();
            int x2 = (1000000 * cos(a2)).round();
            int y2 = (1000000 * sin(a2)).round();
            buffer.writeln('${(x1 + x2) ~/ 2} ${(y1 + y2) ~/ 2}');
          } else {
            buffer.writeln(
              '${rng.nextInt(2000000) - 1000000} ${rng.nextInt(2000000) - 1000000}',
            );
          }
        }
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
