import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/variable_scanner.dart';

void main() {
  test('finds cin and scanf variables including indexed arrays', () {
    final found = VariableScanner().scanVariables('''
      int n, m, a[10];
      cin >> n >> m >> a[0];
      scanf("%d%d", &n, &a[1]);
    ''');
    expect(found, containsAll(['n', 'm', 'a']));
  });

  test('ignores comments and expression-shaped cin values', () {
    final found = VariableScanner().scanVariables('''
      // cin >> fake;
      /* scanf("%d", &ignored); */
      cin >> n + 1 >> good;
    ''');
    expect(found, {'good'});
  });
}
