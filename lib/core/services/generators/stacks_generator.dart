import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class StacksGenerator extends AdversarialGenerator {
  StacksGenerator()
    : super(
        categoryName: 'Stacks/Queues',
        profiles: [
          AdversarialProfile(
            name: 'All Push Then All Pop',
            description:
                'Stack depth=n/2. Tests heap-allocated stack vs system stack.',
          ),
          AdversarialProfile(
            name: 'Alternating Push Pop',
            description: 'Stack never > 1. O(1) per op.',
          ),
          AdversarialProfile(
            name: 'Maximum Bracket Nesting',
            description: 'Stack depth=n/2. Bracket match max nesting.',
          ),
          AdversarialProfile(
            name: 'Sliding Window Maximum',
            description: 'Deque-based O(n). Naive O(n*k) TLEs.',
          ),
          AdversarialProfile(
            name: 'Monotonic Stack Decreasing',
            description: 'Stack fills completely to n then emptied.',
          ),
          AdversarialProfile(
            name: 'Monotonic Stack Increasing',
            description: 'Stack always has 1 element.',
          ),
          AdversarialProfile(
            name: 'Queue via Two Stacks',
            description: 'Amortized O(1) with two stacks.',
          ),
          AdversarialProfile(
            name: 'Largest Rectangle Histogram',
            description: 'Classic monotonic stack O(n).',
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
      case 'All Push Then All Pop':
        buffer.writeln('$n');
        for (int i = 1; i <= n ~/ 2; i++) {
          buffer.writeln('PUSH $i');
        }
        for (int i = 1; i <= n ~/ 2; i++) {
          buffer.writeln('POP');
        }
        if (n % 2 != 0) buffer.writeln('POP'); // Handle odd n
        break;

      case 'Alternating Push Pop':
        buffer.writeln('$n');
        for (int i = 1; i <= n ~/ 2; i++) {
          buffer.writeln('PUSH $i');
          buffer.writeln('POP');
        }
        if (n % 2 != 0) buffer.writeln('POP');
        break;

      case 'Maximum Bracket Nesting':
        buffer.writeln('$n');
        buffer.writeln(
          List.filled(n ~/ 2, '(').join() + List.filled(n ~/ 2, ')').join(),
        );
        break;

      case 'Sliding Window Maximum':
        buffer.writeln('$n');
        buffer.writeln(
          List.generate(n, (_) => rng.nextInt(1000000000) + 1).join(' '),
        );
        buffer.writeln('${max(1, n - 1)}');
        break;

      case 'Monotonic Stack Decreasing':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => n - i).join(' '));
        break;

      case 'Monotonic Stack Increasing':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (i) => i + 1).join(' '));
        break;

      case 'Queue via Two Stacks':
        buffer.writeln('$n');
        for (int i = 1; i <= n ~/ 2; i++) {
          buffer.writeln('ENQUEUE $i');
        }
        for (int i = 1; i <= n ~/ 2; i++) {
          buffer.writeln('DEQUEUE');
        }
        if (n % 2 != 0) buffer.writeln('DEQUEUE');
        break;

      case 'Largest Rectangle Histogram':
        buffer.writeln('$n');
        buffer.writeln(List.generate(n, (_) => rng.nextInt(n) + 1).join(' '));
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
