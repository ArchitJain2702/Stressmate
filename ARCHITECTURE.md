# StressMate architecture

StressMate is a Flutter application with separate execution paths for native desktop and web. The UI and analysis services share the same result models; native execution uses local processes, while browser execution submits a bounded run to the API proxy.

## Main components

- `lib/core/services/generators/` contains deterministic input generators and profiles.
- Constraint parsing, code scanning, category hints, complexity fitting, and verdict aggregation are implemented as Dart services under `lib/core/services/`.
- Riverpod providers in `lib/core/providers/` hold editor state, run status, and results.
- `NativeRunBridge` uses the local C++17 compiler and process runner on desktop. Conditional imports keep `dart:io` out of the web build.
- `WebRunApi` submits and polls runs through the configured API URL. The web frontend contains no Judge0 credential.
- `backend/` exposes `POST /api/v1/runs`, `GET /api/v1/runs/{id}`, `GET /api/v1/config`, and `GET /health`. It forwards submissions to Judge0 and returns normalized scale and brute-force results.

## Run lifecycle

1. The UI parses constraints and lets the user select categories and profiles.
2. It estimates submissions, fetches the configured cap, and asks for confirmation before a web run.
3. The backend validates code and generated inputs, enforces the per-run budget and basic rate/concurrency limits, and queues accepted work.
4. Each Judge0 submission receives CPU, wall-time, memory, stack, and file-size limits. The backend polls until the provider returns a result, then exposes progress and normalized results through the run ID.
5. The UI reports provider failures explicitly. It never substitutes fabricated safe results.

Run state is held in backend memory and expires after 15 minutes. A Render free instance can sleep after inactivity, so its first request may have a cold start. The app does not store submitted code after the run completes.

## Limits and interpretation

- The default run budget is 50 Judge0 submissions and is controlled by `MAX_SUBMISSIONS_PER_RUN` on the server. Repeated timing samples and both solutions in brute-force comparisons count toward the cap.
- Request bodies are capped at 64 MB, code at 64 KB per solution, and each generated input at 8 MB. Failing input shown in the UI is truncated to a bounded preview.
- Static scan findings and complexity fits are heuristic. They should guide investigation, not be read as proof of correctness or asymptotic complexity.
- Native desktop process execution enforces wall-clock time and output limits. Memory measurements depend on the execution provider; local desktop runs do not claim a measured memory limit.

## Deployment

GitHub Actions builds the Flutter web app for `/Stressmate/` and deploys it to GitHub Pages. Render builds the proxy from `backend/Dockerfile`; configure `JUDGE0_URL`, `JUDGE0_RAPIDAPI_KEY`, and the public frontend origin in Render before enabling web execution.
