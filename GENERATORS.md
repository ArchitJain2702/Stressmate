# Adversarial Generators

StressMate implements 17 DSA category generators, each producing a series of edge-case "profiles". These profiles aim to exploit common logic bugs, suboptimal complexities, and memory bounds in C++ competitive programming submissions.

## 1. Arrays
- Max Value / Min Value Arrays
- All Same Element
- Strictly Increasing / Decreasing (reverse sort triggers $O(n^2)$ worst-case in some algorithms)
- Alternating High/Low

## 2. Graphs (Unweighted)
- Star Graph (Central node bottleneck)
- Line Graph (Max recursion depth for DFS)
- Disconnected Components
- Complete Graph / Bipartite Graph

## 3. Graphs (Weighted)
- Negative Weights (Breaks Dijkstra)
- High Variance Weights
- Zero Weight Edges

## 4. Trees
- Star Tree / Line Tree
- Binary / Skewed Binary
- Max Degree / Caterpillar Tree

## 5. Strings
- Single Repeating Character
- Alternating Characters
- Palindromes
- Max Length constraints

## 6. Number Theory
- All Primes
- Powers of 2
- Highly Composite Numbers
- Coprime Pairs / Large GCD Pairs

## 7. Sorting
- Reverse Sorted
- Few Unique Elements
- Nearly Sorted

## 8. DP (1D & 2D)
- Max DP state paths
- All zeroes / All max values
- Sparse obstacles vs Dense obstacles

## 9. Segment Trees
- Point Updates + Range Queries (Max ops)
- Range Updates + Point Queries
- Out of bounds edge checks

## 10. Stacks/Queues
- Push Heavy / Pop Heavy
- Deep Nesting (Valid/Invalid parenthesis)
- Alternating Push/Pop

## 11. Binary Search
- Target Missing
- Target at Extremes (0 or N-1)
- All Identical Elements

## 12. Hashing
- GCC Identity Hash Worst Case ($O(n^2)$ collisions)
- Large Sequential Keys
- Max Distinct Keys

## 13. Heaps
- Monotonic Inserts (Worst case array copies)
- Repeated Elements
- Interleaved Insert/Extract Min

## 14. Backtracking
- Max Recursion Depth Scenarios
- Unsolvable States (N-Queens dead ends)
- Many Valid Paths (Combinatorial explosion)

## 15. Geometry
- Collinear Points
- All Points at Origin
- Convex Hull Worst Cases

## 16. Tries
- Long Identical Prefixes
- Deep Skewed Tries
- Sparse Tries
