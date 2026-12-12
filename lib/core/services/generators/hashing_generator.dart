import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class HashingGenerator extends AdversarialGenerator {
  HashingGenerator()
    : super(
        categoryName: 'Hashing',
        profiles: [
          AdversarialProfile(
            name: 'Hash Collision Attack',
            description: 'GCC identity hash worst case. O(n^2).',
          ),
          AdversarialProfile(
            name: 'All Same Key',
            description:
                'Tests overwrite semantics (map) vs accumulation (multimap).',
          ),
          AdversarialProfile(
            name: 'Sequential Integer Keys',
            description: 'Direct array O(1) vs map O(log n).',
          ),
          AdversarialProfile(
            name: 'Max Distinct Random Keys',
            description: 'Maximum memory usage.',
          ),
          AdversarialProfile(
            name: 'Lookup Heavy 50/50',
            description: 'Tests find() correctness.',
          ),
          AdversarialProfile(
            name: 'Range Query',
            description:
                'unordered_map cannot range query. ordered map needed.',
          ),
          AdversarialProfile(
            name: 'Frequency Small Range',
            description: 'Array of size 11 optimal vs map.',
          ),
          AdversarialProfile(
            name: 'String Keys Same Prefix',
            description: 'String hash collision test. Trie faster.',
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
      case 'Hash Collision Attack':
        int ops = min(n, 50000);
        buffer.writeln('$ops');
        for (int i = 1; i <= ops; i++) {
          buffer.writeln('INSERT ${i * 65536} $i');
        }
        break;

      case 'All Same Key':
        buffer.writeln('$n');
        for (int i = 1; i <= n; i++) {
          buffer.writeln('INSERT 42 $i');
        }
        break;

      case 'Sequential Integer Keys':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        for (int i = 0; i < ops; i++) {
          buffer.writeln('INSERT $i ${i * 2}');
        }
        for (int i = 0; i < ops; i++) {
          buffer.writeln('LOOKUP $i');
        }
        break;

      case 'Max Distinct Random Keys':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(
            'INSERT ${rng.nextInt(1000000000)} ${rng.nextInt(1000)}',
          );
        }
        break;

      case 'Lookup Heavy 50/50':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        List<int> keys = [];
        for (int i = 0; i < ops; i++) {
          int k = rng.nextInt(1000000000);
          keys.add(k);
          buffer.writeln('INSERT $k ${rng.nextInt(100)}');
        }
        for (int i = 0; i < ops; i++) {
          if (rng.nextBool()) {
            buffer.writeln('LOOKUP ${keys[rng.nextInt(ops)]}');
          } else {
            buffer.writeln('LOOKUP ${rng.nextInt(1000000000)}');
          }
        }
        break;

      case 'Range Query':
        int ops = min(n, 50000);
        buffer.writeln('${ops * 2}');
        for (int i = 0; i < ops; i++) {
          buffer.writeln(
            'INSERT ${rng.nextInt(1000000000)} ${rng.nextInt(100)}',
          );
        }
        for (int i = 0; i < ops; i++) {
          int lo = rng.nextInt(1000000000);
          int hi = rng.nextInt(1000000000);
          if (lo > hi) {
            int t = lo;
            lo = hi;
            hi = t;
          }
          buffer.writeln('RANGE $lo $hi');
        }
        break;

      case 'Frequency Small Range':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('INSERT ${rng.nextInt(10) + 1} 1');
        }
        break;

      case 'String Keys Same Prefix':
        int ops = min(n, 2000); // Cap to avoid huge strings and O(N^2) memory
        buffer.writeln('${ops * 2}');
        String alpha = 'abcdefghijklmnopqrstuvwxyz';
        List<String> keysPrefix = [];
        String current = '';
        for (int i = 0; i < ops; i++) {
          current += alpha[i % 26];
          keysPrefix.add(current);
          buffer.writeln('INSERT $current 1');
        }
        for (int i = 0; i < ops; i++) {
          buffer.writeln('LOOKUP ${keysPrefix[rng.nextInt(ops)]}');
        }
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
