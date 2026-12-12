# StressMate

StressMate generates adversarial inputs for competitive programming solutions and helps inspect their runtime behavior. It supports a Flutter desktop app and a browser app with real C++ execution through a server-side Judge0 proxy.

## Features

- 17 generator categories for common data structures and algorithms.
- C++17 compilation and execution with scaling measurements, time limits, and runtime diagnostics.
- Optional optimized-versus-brute-force output comparison.
- Complexity fitting and static performance hints. These are estimates and heuristics, not proofs.
- Browser execution through a backend proxy; the Judge0 key stays on the server.

## Public demo

The intended GitHub Pages URL is [StressMate](https://architjain2702.github.io/Stressmate/). Web execution is available after the Render API is configured with a Judge0 endpoint and API key. Render’s free service can sleep after inactivity, so the first request may take longer to start.

When you run browser tests, the app sends the pasted source and generated inputs to the configured Judge0 execution provider. A run is limited by the server’s `MAX_SUBMISSIONS_PER_RUN` setting (default: 50). The UI previews the estimated submission count before it starts.

## Run locally

### Flutter app

Requirements: Flutter stable and, for native C++ execution, `g++` on `PATH`.

```bash
git clone https://github.com/ArchitJain2702/Stressmate.git
cd Stressmate
flutter pub get
dart run build_runner build -d
flutter run -d macos
```

To run the web frontend locally, set the proxy URL at build/run time:

```bash
flutter run -d chrome --dart-define=STRESSMATE_API_URL=http://localhost:8080
```

### Runner proxy

The proxy needs Node.js 20 or newer and a Judge0 CE endpoint. It does not compile or execute C++ itself; it forwards bounded jobs to Judge0 and normalizes the result.

```bash
cd backend
JUDGE0_URL=https://your-judge0-endpoint \
JUDGE0_RAPIDAPI_KEY=your-key \
JUDGE0_RAPIDAPI_HOST=judge0-ce.p.rapidapi.com \
FRONTEND_ORIGIN=http://localhost:5000 \
npm start
```

Run proxy tests with `npm test` from `backend/`. For local Flutter checks, run `flutter analyze` and `flutter test` from the project root.

## Deployment

- The frontend deploys to GitHub Pages through `.github/workflows/deploy.yml`.
- The API deploys as a Docker web service on Render using `render.yaml`.
- Set `JUDGE0_URL` and `JUDGE0_RAPIDAPI_KEY` in Render. Keep provider credentials out of Flutter build variables and source control.
- `MAX_SUBMISSIONS_PER_RUN` defaults to 50. Keep the Render value aligned with the UI config endpoint; the UI fetches the configured cap.

## Project documentation

- [Architecture](ARCHITECTURE.md)
- [Generator catalogue](GENERATORS.md)

## License

MIT. See [LICENSE](LICENSE).
