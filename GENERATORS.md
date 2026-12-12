# Generator catalogue

StressMate includes deterministic, profile-based input generators for these categories:

1. Arrays
2. Graphs (unweighted)
3. Graphs (weighted)
4. Trees
5. Strings
6. Number theory
7. Sorting
8. Dynamic programming (1D)
9. Dynamic programming (2D)
10. Segment trees
11. Stacks and queues
12. Binary search
13. Hashing
14. Heaps
15. Backtracking
16. Geometry
17. Tries

Each category exposes named profiles in its generator class under `lib/core/services/generators/`. The UI supports selecting categories and individual profiles; choosing no profile chips means all profiles in the selected categories. A generated profile is a test-input shape, not a full problem specification, so confirm that its input format matches the solution you pasted.

Generator output depends on the supplied constraints. Many profiles are intended for standard competitive-programming formats and may cap especially dense graph cases to keep input sizes bounded. A web run also applies request-size and submission limits; the UI previews the estimated submission count and the API reports a clear error if an input exceeds its configured limit.
