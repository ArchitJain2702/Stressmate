import 'cpp_source_utils.dart';

class CategorySelector {
  /// Scans C++ code for category-specific keywords and heuristics.
  /// Returns a set of detected category names matching the UI dropdowns.
  static Set<String> autoSelectCategories(String code) {
    final categories = <String>{};
    final lowerCode = stripCppComments(code).toLowerCase();

    // Arrays
    if (RegExp(r'\b(vector|array)\s*<').hasMatch(lowerCode) ||
        RegExp(r'\b\w+\s*\[[^\]]+\]').hasMatch(lowerCode) ||
        lowerCode.contains('sort(') ||
        lowerCode.contains('lower_bound')) {
      categories.add('Arrays');
    }
    if (RegExp(
      r'\b(sort|stable_sort|partial_sort|nth_element)\s*\(',
    ).hasMatch(lowerCode)) {
      categories.add('Sorting');
    }

    // Graphs (Unweighted & Weighted)
    if (RegExp(r'\b(adj|adjacency|graph|visited)\s*\[').hasMatch(lowerCode) ||
        RegExp(r'\b(bfs|dfs|addedge)\s*\(').hasMatch(lowerCode)) {
      categories.add('Graphs (Unweighted)');
      if (lowerCode.contains('weight') || lowerCode.contains('dist[')) {
        categories.add('Graphs (Weighted)');
      }
    }

    // Trees
    if (RegExp(r'\b(struct|class)\s+(tree)?node\b').hasMatch(lowerCode) ||
        RegExp(r'\b(root|leftchild|rightchild)\b').hasMatch(lowerCode)) {
      categories.add('Trees');
    }

    // Strings
    if (RegExp(r'\b(string|wstring)\s+[a-z_]\w*').hasMatch(lowerCode) ||
        RegExp(r'\.(substr|find|compare)\s*\(').hasMatch(lowerCode)) {
      categories.add('Strings');
    }

    // Number Theory
    if (RegExp(r'\b(__gcd|gcd|isprime|sieve|prime)\b').hasMatch(lowerCode)) {
      categories.add('Number Theory');
    }

    // Sorting

    // DP
    if (lowerCode.contains('dp[') || lowerCode.contains('memo[')) {
      if (lowerCode.contains('][') || lowerCode.contains('dp[i][j]')) {
        categories.add('DP (2D)');
      } else {
        categories.add('DP (1D)');
      }
    }

    // Segment Trees
    if (RegExp(
          r'\b(segmenttree|segtree|fenwick|binaryindexedtree)\b',
        ).hasMatch(lowerCode) ||
        RegExp(r'\b(seg|bit)\s*\[').hasMatch(lowerCode)) {
      categories.add('Segment Trees');
    }

    // Stacks/Queues
    if (lowerCode.contains('stack<') ||
        lowerCode.contains('queue<') ||
        lowerCode.contains('deque<')) {
      categories.add('Stacks/Queues');
    }

    // Binary Search
    if (lowerCode.contains('mid =') ||
        lowerCode.contains('mid=') ||
        lowerCode.contains('while(lo<=hi)') ||
        lowerCode.contains('lower_bound')) {
      categories.add('Binary Search');
    }

    // Hashing
    if (lowerCode.contains('unordered_map') ||
        lowerCode.contains('unordered_set') ||
        lowerCode.contains('hash<')) {
      categories.add('Hashing');
    }

    // Heaps
    if (lowerCode.contains('priority_queue') ||
        lowerCode.contains('make_heap') ||
        lowerCode.contains('push_heap')) {
      categories.add('Heaps');
    }

    // Backtracking
    if (RegExp(r'\b(backtrack|backtracking)\s*\(').hasMatch(lowerCode)) {
      categories.add('Backtracking');
    }

    // Geometry
    if (RegExp(r'\bstruct\s+point\b').hasMatch(lowerCode) ||
        lowerCode.contains('cross(') ||
        lowerCode.contains('dot(') ||
        lowerCode.contains('atan2') ||
        lowerCode.contains('convex_hull')) {
      categories.add('Geometry');
    }

    // Tries
    if (RegExp(r'\btrie(node)?\b').hasMatch(lowerCode) ||
        RegExp(r'\btrie\s*<').hasMatch(lowerCode)) {
      categories.add('Tries');
    }

    return categories;
  }
}
