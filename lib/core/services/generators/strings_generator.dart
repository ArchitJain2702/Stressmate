import 'dart:math';
import '../constraint_parser.dart';
import 'base_generator.dart';

class StringsGenerator extends AdversarialGenerator {
  StringsGenerator()
    : super(
        categoryName: 'Strings',
        profiles: [
          AdversarialProfile(
            name: 'All Same Character',
            description: 'KMP worst case. Z-function.',
          ),
          AdversarialProfile(
            name: 'Full Palindrome',
            description: 'Manacher\'s algorithm needed.',
          ),
          AdversarialProfile(
            name: 'Anti-Palindrome',
            description: 'No substring of length > 2 is palindrome.',
          ),
          AdversarialProfile(
            name: 'Cycling Alphabet',
            description: 'Tests 26-char assumption when n > 26.',
          ),
          AdversarialProfile(
            name: 'Maximum Length Random',
            description: 'Hash collision test.',
          ),
          AdversarialProfile(
            name: 'Periodic Pattern Period=3',
            description: 'Z-function and KMP period detection.',
          ),
          AdversarialProfile(
            name: 'Rabin-Karp Worst Case',
            description: 'Forces O(n*k) fallback string comparison.',
          ),
          AdversarialProfile(
            name: 'Suffix Array Worst Case',
            description: 'Naive suffix sort O(n^2 log n). SA-IS O(n) required.',
          ),
        ],
      );

  @override
  String generate(
    AdversarialProfile profile,
    Map<String, VariableInfo> constraints,
  ) {
    int n = constraints['n']?.maxVal ?? 100000;

    switch (profile.name) {
      case 'All Same Character':
        return '$n\n${List.filled(n, 'a').join()}\n';

      case 'Full Palindrome':
        String abba = 'abba';
        int reps = n ~/ 4;
        String res = (abba * reps) + abba.substring(0, n % 4);
        return '$n\n$res\n';

      case 'Anti-Palindrome':
        int reps = n ~/ 2;
        String res = ('ab' * reps) + (n % 2 == 1 ? 'a' : '');
        return '$n\n$res\n';

      case 'Cycling Alphabet':
        String alpha = 'abcdefghijklmnopqrstuvwxyz';
        int reps = (n ~/ 26) + 1;
        String res = (alpha * reps).substring(0, n);
        return '$n\n$res\n';

      case 'Maximum Length Random':
        final rng = Random(42);
        final chars = List.generate(
          n,
          (_) => String.fromCharCode(97 + rng.nextInt(26)),
        );
        return '$n\n${chars.join()}\n';

      case 'Periodic Pattern Period=3':
        String abc = 'abc';
        int reps = (n ~/ 3) + 1;
        String res = (abc * reps).substring(0, n);
        return '$n\n$res\n';

      case 'Rabin-Karp Worst Case':
        // Spec: Text='a'*n, Pattern='a'*(min(n~/2,100))+'b'. Output both.
        String text = List.filled(n, 'a').join();
        int pLen = min(n ~/ 2, 100);
        String pattern = '${List.filled(pLen, 'a').join()}b';
        // Format: n m \n text \n pattern
        return '$n ${pattern.length}\n$text\n$pattern\n';

      case 'Suffix Array Worst Case':
        String res = '${List.filled(n - 1, 'a').join()}b';
        return '$n\n$res\n';

      default:
        return '$n\n${List.filled(n, 'a').join()}\n';
    }
  }
}
