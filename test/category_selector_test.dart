import 'package:flutter_test/flutter_test.dart';
import 'package:stressmate/core/services/category_selector.dart';

void main() {
  test(
    'ignores commented keywords and recognizes explicit graph/sort signals',
    () {
      final categories = CategorySelector.autoSelectCategories('''
      // dfs(adj) should not count
      #include <algorithm>
      void solve() { std::sort(values.begin(), values.end()); }
      vector<vector<int>> graph;
      void bfs(int start) {}
    ''');
      expect(
        categories,
        containsAll(['Arrays', 'Sorting', 'Graphs (Unweighted)']),
      );
      expect(categories, isNot(contains('Tries')));
    },
  );

  test('does not classify generic helper names as segment trees or tries', () {
    final categories = CategorySelector.autoSelectCategories(
      'void insert() { } void query() { }',
    );
    expect(categories, isNot(contains('Segment Trees')));
    expect(categories, isNot(contains('Tries')));
  });
}
