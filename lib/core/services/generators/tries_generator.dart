import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class TriesGenerator extends AdversarialGenerator {
  TriesGenerator()
    : super(
        categoryName: 'Tries',
        profiles: [
          AdversarialProfile(
            name: 'All Strings Shared Prefix (Deep Trie)',
            description: 'Trie: single branch depth=max_len.',
          ),
          AdversarialProfile(
            name: 'All Distinct Random Strings',
            description: 'Trie: wide and shallow. Max nodes=n*8.',
          ),
          AdversarialProfile(
            name: 'Full 26-Alphabet',
            description: 'All 26 root children non-null.',
          ),
          AdversarialProfile(
            name: 'Single Character Strings',
            description: 'Trie depth=1. All nodes at level 1.',
          ),
          AdversarialProfile(
            name: 'XOR Trie Maximum Pair',
            description: 'O(n^2) pairs TLEs. XOR trie needed.',
          ),
          AdversarialProfile(
            name: 'LCP Stress',
            description: 'Suffix array: all suffixes share long prefix.',
          ),
          AdversarialProfile(
            name: 'Aho-Corasick Stress',
            description: 'Tests AC automaton.',
          ),
          AdversarialProfile(
            name: 'Suffix Array Construction',
            description: 'All suffixes share n-1 char prefix.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 10000;
    final buffer = StringBuffer();
    final rng = Random(42);

    switch (profile.name) {
      case 'All Strings Shared Prefix (Deep Trie)':
        int strings = min(n, 10000);
        buffer.writeln('$strings');
        String alpha = 'abcdefghijklmnopqrstuvwxyz';
        String current = '';
        for (int i = 0; i < strings; i++) {
          current += alpha[i % 26];
          buffer.writeln(current);
        }
        break;

      case 'All Distinct Random Strings':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(
            List.generate(
              8,
              (_) => String.fromCharCode(97 + rng.nextInt(26)),
            ).join(),
          );
        }
        break;

      case 'Full 26-Alphabet':
        buffer.writeln('$n');
        for (int i = 0; i < 26; i++) {
          buffer.writeln(String.fromCharCode(97 + i));
        }
        for (int i = 26; i < n; i++) {
          buffer.writeln(
            List.generate(
              5,
              (_) => String.fromCharCode(97 + rng.nextInt(26)),
            ).join(),
          );
        }
        break;

      case 'Single Character Strings':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln(String.fromCharCode(97 + (i % 26)));
        }
        break;

      case 'XOR Trie Maximum Pair':
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          // 30-bit integers
          buffer.writeln('${rng.nextInt(1073741824)}');
        }
        break;

      case 'LCP Stress':
        int len = min(n, 10000);
        buffer.writeln('$len');
        String base = List.filled(len ~/ 10, 'a').join() + 'b';
        for (int i = 0; i < len; i++) {
          buffer.writeln(base);
        }
        break;

      case 'Aho-Corasick Stress':
        int k = min(100, max(2, sqrt(n).floor()));
        buffer.writeln('$k');
        int patLen = k;
        List<String> patterns = [];
        for (int i = 0; i < k; i++) {
          String p = List.generate(
            patLen,
            (_) => rng.nextBool() ? 'a' : 'b',
          ).join();
          patterns.add(p);
          buffer.writeln(p);
        }
        // Text
        int textLen = min(n, 10000);
        String text = List.generate(
          textLen,
          (_) => rng.nextBool() ? 'a' : 'b',
        ).join();
        buffer.writeln(text);
        break;

      case 'Suffix Array Construction':
        int len = min(n, 100000);
        buffer.writeln('$len');
        buffer.writeln(List.filled(len - 1, 'a').join() + 'b');
        break;

      default:
        buffer.writeln('0');
    }

    return buffer.toString();
  }
}
