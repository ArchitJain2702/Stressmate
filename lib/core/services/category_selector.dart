class CategorySelector {
  static Set<String> autoSelectCategories(String code) {
    final categories = <String>{};
    
    if (code.contains('vector<int>') || code.contains('int a[')) {
      categories.add('Arrays');
    }
    if (code.contains('adj') || code.contains('vector<vector<int>>') || code.contains('dfs') || code.contains('bfs')) {
      categories.add('Graphs (Unweighted)');
    }
    if (code.contains('pair<int, int>') && code.contains('adj')) {
      categories.add('Graphs (Weighted)');
    }
    if (code.contains('TreeNode') || code.contains('left') && code.contains('right')) {
      categories.add('Trees');
    }
    if (code.contains('string ') || code.contains('substr')) {
      categories.add('Strings');
    }
    if (code.contains('%') || code.contains('gcd')) {
      categories.add('Number Theory');
    }
    if (code.contains('sort(')) {
      categories.add('Sorting');
    }
    if (code.contains('dp[') || code.contains('memo[')) {
      categories.add('DP (1D)');
      if (RegExp(r'dp\[.*\]\[.*\]').hasMatch(code)) {
        categories.add('DP (2D)');
      }
    }
    if (code.contains('build(') || code.contains('query(') || code.contains('update(')) {
      categories.add('Segment Trees');
    }
    if (code.contains('stack<') || code.contains('queue<')) {
      categories.add('Stacks/Queues');
    }
    if (code.contains('while(l <= r)') || code.contains('while (l <= r)')) {
      categories.add('Binary Search');
    }
    if (code.contains('unordered_map') || code.contains('unordered_set') || code.contains('map<')) {
      categories.add('Hashing');
    }
    if (code.contains('priority_queue')) {
      categories.add('Heaps');
    }
    return categories;
  }
}
