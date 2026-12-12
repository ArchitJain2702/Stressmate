import http from 'node:http';
import { randomUUID } from 'node:crypto';

const DEFAULT_MAX_SUBMISSIONS = 50;
const MAX_BODY_BYTES = 64_000_000;
const MAX_CODE_BYTES = 64_000;
const MAX_INPUT_BYTES = 8_000_000;
const BREAKING_INPUT_PREVIEW_BYTES = 16_000;
const RUN_TTL_MS = 15 * 60_000;
const MAX_ACTIVE_RUNS = 2;

export function createApp({ env = process.env, fetchImpl = fetch } = {}) {
  const runs = new Map();
  const requestBuckets = new Map();
  const maxSubmissions = parsePositiveInt(env.MAX_SUBMISSIONS_PER_RUN, DEFAULT_MAX_SUBMISSIONS);
  const allowedOrigin = env.FRONTEND_ORIGIN || '*';

  const app = http.createServer(async (req, res) => {
    applyCors(req, res, allowedOrigin);
    if (req.method === 'OPTIONS') {
      res.writeHead(204).end();
      return;
    }

    const url = new URL(req.url || '/', 'http://localhost');
    if (req.method === 'GET' && url.pathname === '/health') {
      sendJson(res, 200, { ok: true, providerConfigured: Boolean(env.JUDGE0_URL), maxSubmissions });
      return;
    }
    if (req.method === 'GET' && url.pathname === '/api/v1/config') {
      sendJson(res, 200, { maxSubmissions, codeLimitBytes: MAX_CODE_BYTES, inputLimitBytes: MAX_INPUT_BYTES });
      return;
    }

    if (req.method === 'POST' && url.pathname === '/api/v1/runs') {
      const ip = req.socket.remoteAddress || 'unknown';
      if (!allowRequest(requestBuckets, ip)) {
        sendJson(res, 429, { error: 'Too many run requests. Please wait and try again.' });
        return;
      }

      let payload;
      try {
        payload = await readJson(req);
      } catch (error) {
        sendJson(res, error.statusCode || 400, { error: error.message });
        return;
      }

      const validation = validateRun(payload, maxSubmissions);
      if (validation.error) {
        sendJson(res, validation.statusCode, { error: validation.error, maxSubmissions });
        return;
      }
      if (!env.JUDGE0_URL) {
        sendJson(res, 503, { error: 'C++ execution is not configured on this server.' });
        return;
      }
      if ([...runs.values()].filter((run) => run.status === 'queued' || run.status === 'running').length >= MAX_ACTIVE_RUNS) {
        sendJson(res, 503, { error: 'The runner is busy. Please try again shortly.' });
        return;
      }

      pruneRuns(runs);
      const id = randomUUID();
      const run = {
        id,
        status: 'queued',
        progress: 0,
        total: validation.total,
        maxSubmissions,
        results: [],
        bruteForceResult: null,
        createdAt: Date.now(),
        updatedAt: Date.now(),
      };
      runs.set(id, run);
      void executeRun(run, payload, env, fetchImpl).catch((error) => {
        run.status = 'failed';
        run.error = safeError(error);
        run.updatedAt = Date.now();
      });
      sendJson(res, 202, publicRun(run));
      return;
    }

    const runMatch = url.pathname.match(/^\/api\/v1\/runs\/([0-9a-f-]+)$/i);
    if (req.method === 'GET' && runMatch) {
      const run = runs.get(runMatch[1]);
      if (!run) {
        sendJson(res, 404, { error: 'Run not found or expired.' });
        return;
      }
      sendJson(res, 200, publicRun(run));
      return;
    }

    sendJson(res, 404, { error: 'Not found.' });
  });

  return app;
}

function validateRun(payload, maxSubmissions) {
  if (!payload || typeof payload !== 'object' || typeof payload.solutionCode !== 'string') {
    return { statusCode: 400, error: 'solutionCode is required.' };
  }
  if (Buffer.byteLength(payload.solutionCode, 'utf8') > MAX_CODE_BYTES) {
    return { statusCode: 413, error: 'Solution code exceeds the 64 KB limit.' };
  }
  if (!Array.isArray(payload.profiles) || payload.profiles.length === 0) {
    return { statusCode: 400, error: 'At least one profile is required.' };
  }
  const bruteEnabled = typeof payload.bruteCode === 'string' && payload.bruteCode.trim().length > 0;
  if (payload.bruteCode && !bruteEnabled) {
    return { statusCode: 400, error: 'Brute-force code must not be blank.' };
  }
  if (bruteEnabled && Buffer.byteLength(payload.bruteCode, 'utf8') > MAX_CODE_BYTES) {
    return { statusCode: 413, error: 'Brute-force code exceeds the 64 KB limit.' };
  }

  let total = 0;
  for (const profile of payload.profiles) {
    if (!profile || typeof profile.name !== 'string' || !Array.isArray(profile.cases) || profile.cases.length === 0) {
      return { statusCode: 400, error: 'Each profile needs a name and at least one generated case.' };
    }
    for (const testCase of profile.cases) {
      if (!Number.isInteger(testCase.n) || testCase.n < 1 || typeof testCase.input !== 'string') {
        return { statusCode: 400, error: 'Every generated case needs a positive n and string input.' };
      }
      if (Buffer.byteLength(testCase.input, 'utf8') > MAX_INPUT_BYTES) {
        return { statusCode: 413, error: 'A generated input exceeds the 8 MB per-case limit.' };
      }
      total += parseRepeats(testCase.repeats);
    }
  }

  if (bruteEnabled) {
    if (!Array.isArray(payload.bruteCases) || payload.bruteCases.length === 0) {
      return { statusCode: 400, error: 'Brute-force runs require generated comparison cases.' };
    }
    for (const testCase of payload.bruteCases) {
      if (typeof testCase.input !== 'string' || Buffer.byteLength(testCase.input, 'utf8') > MAX_INPUT_BYTES) {
        return { statusCode: 400, error: 'Invalid or oversized brute-force input.' };
      }
    }
    if (payload.bruteCode.trim().length < 1) return { statusCode: 400, error: 'Brute-force code must not be blank.' };
    total += payload.bruteCases.length * 2;
  }

  if (total > maxSubmissions) {
    return { statusCode: 413, error: `This run needs ${total} submissions; the configured limit is ${maxSubmissions}. Select fewer profiles or scales.` };
  }
  return { total };
}

async function executeRun(run, payload, env, fetchImpl) {
  run.status = 'running';
  run.updatedAt = Date.now();
  const timeLimit = clampNumber(payload.timeLimitSeconds, 0.1, 5, 2);
  const memoryLimitKb = clampNumber(payload.memoryLimitKb, 16_000, 256_000, 128_000);

  for (const profile of payload.profiles) {
    const profileResult = {
      profileName: profile.name,
      description: profile.description || '',
      scaleResults: [],
      worstVerdict: 'safe',
    };
    run.results.push(profileResult);
    for (const testCase of profile.cases) {
      const repetitions = [];
      for (let repeat = 0; repeat < parseRepeats(testCase.repeats); repeat += 1) {
        repetitions.push(await submitToJudge0(payload.solutionCode, testCase.input, timeLimit, memoryLimitKb, env, fetchImpl));
        run.progress += 1;
        run.updatedAt = Date.now();
        if (repetitions.at(-1).verdict !== 'safe') break;
      }
      const result = summarizeRepetitions(repetitions);
      profileResult.scaleResults.push({
        n: testCase.n,
        ...result,
        breakingInput: result.verdict === 'safe' ? undefined : testCase.input.slice(0, BREAKING_INPUT_PREVIEW_BYTES),
        breakingInputTruncated: result.verdict !== 'safe' && Buffer.byteLength(testCase.input, 'utf8') > BREAKING_INPUT_PREVIEW_BYTES,
      });
      profileResult.worstVerdict = worseVerdict(profileResult.worstVerdict, result.verdict);
    }
  }

  if (payload.bruteCode && payload.bruteCases?.length) {
    const mismatches = [];
    let roundsCompleted = 0;
    let errorMessage;
    let bruteVerdict = 'safe';
    for (let index = 0; index < payload.bruteCases.length; index += 1) {
      const input = payload.bruteCases[index].input;
      const optimized = await submitToJudge0(payload.solutionCode, input, timeLimit, memoryLimitKb, env, fetchImpl);
      run.progress += 1;
      roundsCompleted += 1;
      const brute = await submitToJudge0(payload.bruteCode, input, timeLimit, memoryLimitKb, env, fetchImpl);
      run.progress += 1;
      if (optimized.verdict !== 'safe' || brute.verdict !== 'safe') {
        errorMessage = `A solution did not complete normally in comparison round ${index + 1}.`;
        bruteVerdict = [optimized, brute].find((result) => result.verdict !== 'safe')?.verdict || 'crash';
        break;
      }
      if (optimized.verdict === 'safe' && brute.verdict === 'safe' && normalizeOutput(optimized.output) !== normalizeOutput(brute.output)) {
        mismatches.push({ input, outputA: optimized.output, outputB: brute.output, roundNumber: index + 1 });
      }
      run.updatedAt = Date.now();
      if (mismatches.length >= 5) break;
    }
    run.bruteForceResult = {
      mismatches,
      roundsCompleted,
      verdict: errorMessage ? bruteVerdict : mismatches.length ? 'wrongAnswer' : 'safe',
      errorMessage,
    };
  }

  run.status = 'completed';
  run.updatedAt = Date.now();
}

async function submitToJudge0(sourceCode, stdin, timeLimit, memoryLimitKb, env, fetchImpl) {
  const base = env.JUDGE0_URL.replace(/\/$/, '');
  const headers = { 'Content-Type': 'application/json' };
  if (env.JUDGE0_RAPIDAPI_KEY) headers['X-RapidAPI-Key'] = env.JUDGE0_RAPIDAPI_KEY;
  if (env.JUDGE0_RAPIDAPI_HOST) headers['X-RapidAPI-Host'] = env.JUDGE0_RAPIDAPI_HOST;
  if (env.JUDGE0_AUTH_TOKEN) headers['X-Auth-Token'] = env.JUDGE0_AUTH_TOKEN;

  const submitUrl = new URL(`${base}/submissions`, base);
  submitUrl.searchParams.set('base64_encoded', 'true');
  submitUrl.searchParams.set('wait', 'false');
  const response = await fetchImpl(submitUrl, {
    method: 'POST',
    headers,
    body: JSON.stringify({
      source_code: Buffer.from(sourceCode, 'utf8').toString('base64'),
      language_id: Number(env.JUDGE0_CPP_LANGUAGE_ID || 54),
      stdin: Buffer.from(stdin, 'utf8').toString('base64'),
      cpu_time_limit: timeLimit,
      cpu_extra_time: 0.5,
      wall_time_limit: Math.max(2, timeLimit * 3),
      memory_limit: memoryLimitKb,
      stack_limit: Math.min(memoryLimitKb, 64_000),
      max_file_size: 1024,
    }),
  });
  if (!response.ok) throw new Error(`Judge0 rejected the submission (${response.status}).`);
  const created = await response.json();
  if (!created.token) throw new Error('Judge0 did not return a submission token.');

  const resultUrl = new URL(`${base}/submissions/${encodeURIComponent(created.token)}`, base);
  resultUrl.searchParams.set('base64_encoded', 'true');
  resultUrl.searchParams.set('fields', 'stdout,stderr,compile_output,message,status,time,memory,exit_code,exit_signal');
  const deadline = Date.now() + Math.max(20_000, (timeLimit + 15) * 1000);
  while (Date.now() < deadline) {
    await new Promise((resolve) => setTimeout(resolve, 750));
    const polled = await fetchImpl(resultUrl, { headers });
    if (!polled.ok) throw new Error(`Judge0 status request failed (${polled.status}).`);
    const data = await polled.json();
    if ([1, 2].includes(data.status?.id)) continue;
    return normalizeJudgeResult(data, memoryLimitKb);
  }
  return { verdict: 'tle', timeMs: Math.round(timeLimit * 1000), output: '', errorMsg: 'Runner queue timed out.' };
}

function normalizeJudgeResult(data, memoryLimitKb) {
  const status = data.status?.id;
  const output = decodeMaybeBase64(data.stdout || '');
  const stderr = decodeMaybeBase64(data.stderr || '');
  const compileOutput = decodeMaybeBase64(data.compile_output || '');
  let verdict = 'crash';
  if (status === 3) verdict = 'safe';
  else if (status === 4) verdict = 'wrongAnswer';
  else if (status === 5) verdict = 'tle';
  else if (status === 6) verdict = 'compilationError';
  else if (
    Number(data.exit_signal) === 9 &&
    Number(data.memory) >= memoryLimitKb * 0.9
  ) verdict = 'memoryLimit';
  const errorMsg = compileOutput || stderr || data.message || data.status?.description || undefined;
  return {
    verdict,
    timeMs: Math.round(Number(data.time || 0) * 1000),
    memoryKb: Number(data.memory || 0),
    output: output.slice(0, BREAKING_INPUT_PREVIEW_BYTES),
    errorMsg: verdict === 'memoryLimit' ? 'Memory limit exceeded.' : errorMsg,
  };
}

function decodeMaybeBase64(value) {
  if (!value) return '';
  try { return Buffer.from(value, 'base64').toString('utf8'); } catch { return String(value); }
}

function normalizeOutput(output) {
  return String(output || '').trim().split(/\s+/).filter(Boolean).join(' ');
}

function parseRepeats(value) {
  const repeats = Number.isInteger(value) ? value : 1;
  return Math.max(1, Math.min(3, repeats));
}

function summarizeRepetitions(results) {
  if (results.some((result) => result.verdict !== 'safe')) return results.find((result) => result.verdict !== 'safe');
  const times = results.map((result) => result.timeMs).sort((left, right) => left - right);
  const memory = Math.max(...results.map((result) => result.memoryKb || 0));
  return { ...results[0], timeMs: times[Math.floor(times.length / 2)], memoryKb: memory };
}

function worseVerdict(left, right) {
  const order = ['safe', 'risky', 'tle', 'wrongAnswer', 'memoryLimit', 'crash', 'compilationError'];
  return order.indexOf(right) > order.indexOf(left) ? right : left;
}

function publicRun(run) {
  return {
    id: run.id,
    status: run.status,
    progress: run.progress,
    total: run.total,
    maxSubmissions: run.maxSubmissions,
    results: run.results.filter((profile) => profile.scaleResults.length > 0),
    bruteForceResult: run.bruteForceResult,
    error: run.error,
  };
}

function applyCors(req, res, allowedOrigin) {
  const origin = req.headers.origin;
  if (allowedOrigin === '*' || origin === allowedOrigin) {
    res.setHeader('Access-Control-Allow-Origin', allowedOrigin === '*' ? '*' : origin);
  }
  res.setHeader('Vary', 'Origin');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
}

function allowRequest(buckets, ip) {
  const now = Date.now();
  const current = buckets.get(ip) || { start: now, count: 0 };
  if (now - current.start > 60_000) {
    current.start = now;
    current.count = 0;
  }
  current.count += 1;
  buckets.set(ip, current);
  return current.count <= 4;
}

async function readJson(req) {
  const chunks = [];
  let length = 0;
  for await (const chunk of req) {
    length += chunk.length;
    if (length > MAX_BODY_BYTES) throw Object.assign(new Error('Request body exceeds 64 MB.'), { statusCode: 413 });
    chunks.push(chunk);
  }
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8')); }
  catch { throw Object.assign(new Error('Request body must be valid JSON.'), { statusCode: 400 }); }
}

function sendJson(res, statusCode, value) {
  const body = JSON.stringify(value);
  res.writeHead(statusCode, { 'Content-Type': 'application/json; charset=utf-8', 'Content-Length': Buffer.byteLength(body) });
  res.end(body);
}

function pruneRuns(runs) {
  const cutoff = Date.now() - RUN_TTL_MS;
  for (const [id, run] of runs) if (run.updatedAt < cutoff) runs.delete(id);
}

function parsePositiveInt(value, fallback) {
  const parsed = Number.parseInt(value || '', 10);
  return Number.isInteger(parsed) && parsed > 0 ? Math.min(parsed, 500) : fallback;
}

function clampNumber(value, min, max, fallback) {
  const number = Number(value);
  return Number.isFinite(number) ? Math.max(min, Math.min(max, number)) : fallback;
}

function safeError(error) {
  return error instanceof Error ? error.message : 'Unexpected runner error.';
}

if (process.argv[1] && new URL(import.meta.url).pathname === process.argv[1]) {
  const port = Number(process.env.PORT || 8080);
  createApp().listen(port, '0.0.0.0', () => console.log(`StressMate API listening on ${port}`));
}
