import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/static_scanner.dart';

void main() {
  test(
    'does not scan commented code or flag local vectors as by-value parameters',
    () {
      const code = '''
      // unordered_map<int, int> unsafe;
      void mainWork() {
        vector<int> values;
      }
    ''';
      final findings = CodeScanner().scan(code, const {});
      expect(
        findings.map((finding) => finding.ruleId),
        isNot(contains('SC-02')),
      );
      expect(
        findings.map((finding) => finding.ruleId),
        isNot(contains('SC-03')),
      );
    },
  );

  test(
    'finds a vector passed by value and describes hash risk as advisory',
    () {
      const code = '''
      void process(vector<int> values) {}
      unordered_map<int, int> counts;
    ''';
      final findings = CodeScanner().scan(code, const {});
      expect(findings.map((finding) => finding.ruleId), contains('SC-03'));
      expect(
        findings.where((finding) => finding.ruleId == 'SC-02').single.severity,
        'LOW',
      );
    },
  );
}
