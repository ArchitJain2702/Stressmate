import '../constraint_parser.dart';
import 'base_generator.dart';

class NumberTheoryGenerator extends AdversarialGenerator {
  NumberTheoryGenerator()
    : super(
        categoryName: 'Number Theory',
        profiles: [
          AdversarialProfile(
            name: 'Consecutive Fibonacci Pairs',
            description: 'GCD WORST CASE: maximum Euclidean iterations.',
          ),
          AdversarialProfile(
            name: 'Large Primes Near 10^9',
            description:
                'Primality/factoring stress. Trial division must reach sqrt(10^9).',
          ),
          AdversarialProfile(
            name: 'All Same Max Value',
            description: 'LCM overflows long long.',
          ),
          AdversarialProfile(
            name: 'Highly Composite Numbers',
            description: 'Divisor enumeration: 720720 has 240 divisors.',
          ),
          AdversarialProfile(
            name: 'Powers of Two',
            description: 'Tests bit manipulation shortcuts.',
          ),
          AdversarialProfile(
            name: 'Coprime Consecutive Pairs',
            description: 'GCD=1 in 1 step.',
          ),
          AdversarialProfile(
            name: 'Sieve Stress',
            description: 'Sieve O(n log log n). Cap n at 10^7.',
          ),
          AdversarialProfile(
            name: 'Modular Exponentiation Edge Cases',
            description: 'base*base overflows long long before mod.',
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

    switch (profile.name) {
      case 'Consecutive Fibonacci Pairs':
        List<int> f = [1, 1];
        while (true) {
          int next = f[f.length - 1] + f[f.length - 2];
          if (next > 1000000000) break;
          f.add(next);
        }
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('${f[i % f.length]} ${f[(i + 1) % f.length]}');
        }
        break;

      case 'Large Primes Near 10^9':
        List<int> primes = [
          999999937,
          999999893,
          998244353,
          1000000007,
          999999877,
          999999613,
        ];
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('${primes[i % primes.length]}');
        }
        break;

      case 'All Same Max Value':
        int maxVal = constraints['a']?.maxVal ?? 1000000000;
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('$maxVal');
        }
        break;

      case 'Highly Composite Numbers':
        List<int> hcn = [720720, 831600, 2882880, 36756720, 735134400];
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('${hcn[i % hcn.length]}');
        }
        break;

      case 'Powers of Two':
        List<int> p2 = [];
        int current = 1;
        while (current <= 1000000000) {
          p2.add(current);
          current *= 2;
        }
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('${p2[i % p2.length]}');
        }
        break;

      case 'Coprime Consecutive Pairs':
        List<int> largePrimes = [999999937, 999999893, 998244353, 1000000007];
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          int p = largePrimes[i % largePrimes.length];
          buffer.writeln('$p ${p + 1}');
        }
        break;

      case 'Sieve Stress':
        int limit = n > 10000000 ? 10000000 : n; // Cap at 10^7
        buffer.writeln('$limit');
        break;

      case 'Modular Exponentiation Edge Cases':
        buffer.writeln('5');
        buffer.writeln('1000000000 1000000000 1000000007');
        buffer.writeln('2 1000000000000000000 998244353');
        buffer.writeln('0 0 7');
        buffer.writeln('1 1000000000 1');
        buffer.writeln('1000000000 0 1000000007');
        break;

      default:
        buffer.writeln('$n');
        for (int i = 0; i < n; i++) {
          buffer.writeln('1');
        }
    }

    return buffer.toString();
  }
}
