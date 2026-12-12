import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/server.js';

async function withServer(options, action) {
  const app = createApp(options);
  await new Promise((resolve) => app.listen(0, '127.0.0.1', resolve));
  const address = app.address();
  try { await action(`http://127.0.0.1:${address.port}`); }
  finally { await new Promise((resolve) => app.close(resolve)); }
}

test('rejects work over the configurable per-run submission budget', async () => {
  await withServer({ env: { MAX_SUBMISSIONS_PER_RUN: '3' } }, async (base) => {
    const response = await fetch(`${base}/api/v1/runs`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        solutionCode: 'int main(){}',
        profiles: [{ name: 'arrays', cases: [{ n: 1, input: '1\n' }, { n: 2, input: '2\n' }] }],
        bruteCode: 'int main(){}',
        bruteCases: [{ input: '1\n' }],
      }),
    });
    assert.equal(response.status, 413);
    assert.match((await response.json()).error, /needs 4 submissions/);
  });
});

test('runs real provider submissions through the async run API and normalizes results', async () => {
  let calls = 0;
  const fetchImpl = async (url, init) => {
    calls += 1;
    if (init?.method === 'POST') return Response.json({ token: 'submission-1' }, { status: 201 });
    return Response.json({
      status: { id: 3, description: 'Accepted' },
      stdout: Buffer.from('OK\n').toString('base64'),
      time: '0.012',
      memory: 256,
    });
  };
  await withServer({ env: { JUDGE0_URL: 'https://runner.example', MAX_SUBMISSIONS_PER_RUN: '2' }, fetchImpl }, async (base) => {
    const created = await fetch(`${base}/api/v1/runs`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        solutionCode: 'int main(){}',
        profiles: [{ name: 'arrays', cases: [{ n: 3, input: '3\n' }] }],
        timeLimitSeconds: 1,
      }),
    });
    assert.equal(created.status, 202);
    const run = await created.json();
    let completed;
    for (let attempt = 0; attempt < 150; attempt += 1) {
      const response = await fetch(`${base}/api/v1/runs/${run.id}`);
      completed = await response.json();
      if (completed.status === 'completed' || completed.status === 'failed') break;
      await new Promise((resolve) => setTimeout(resolve, 20));
    }
    assert.equal(completed.status, 'completed');
    assert.equal(completed.results[0].scaleResults[0].verdict, 'safe');
    assert.equal(completed.results[0].scaleResults[0].output, 'OK\n');
    assert.equal(completed.results[0].scaleResults[0].timeMs, 12);
    assert.equal(calls, 2);
  });
});

test('does not start runs when provider credentials/config are absent', async () => {
  await withServer({}, async (base) => {
    const response = await fetch(`${base}/api/v1/runs`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ solutionCode: 'int main(){}', profiles: [{ name: 'x', cases: [{ n: 1, input: '' }] }] }),
    });
    assert.equal(response.status, 503);
    assert.match((await response.json()).error, /not configured/);
  });
});

test('reports provider failures as failed runs without fabricated results', async () => {
  const fetchImpl = async (url, init) => {
    if (init?.method === 'POST') return Response.json({ message: 'quota exceeded' }, { status: 402 });
    throw new Error(`unexpected provider request: ${url}`);
  };
  await withServer({ env: { JUDGE0_URL: 'https://runner.example' }, fetchImpl }, async (base) => {
    const created = await fetch(`${base}/api/v1/runs`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        solutionCode: 'int main(){}',
        profiles: [{ name: 'arrays', cases: [{ n: 3, input: '3\\n' }] }],
      }),
    });
    assert.equal(created.status, 202);
    const { id } = await created.json();
    let run;
    for (let attempt = 0; attempt < 150; attempt += 1) {
      const response = await fetch(`${base}/api/v1/runs/${id}`);
      run = await response.json();
      if (run.status === 'failed') break;
      await new Promise((resolve) => setTimeout(resolve, 20));
    }
    assert.equal(run.status, 'failed');
    assert.match(run.error, /rejected the submission \(402\)/);
    assert.deepEqual(run.results, []);
  });
});

test('maps timeouts, crashes, and memory kills to distinct verdicts', async () => {
  let nextToken = 0;
  const providerResults = [
    { status: { id: 5, description: 'Time Limit Exceeded' }, time: '1.2', memory: 300 },
    { status: { id: 7, description: 'Runtime Error (SIGSEGV)' }, time: '0.01', memory: 12000, exit_signal: 11 },
    { status: { id: 12, description: 'Runtime Error (Other)' }, time: '0.03', memory: 125000, exit_signal: 9 },
  ];
  const fetchImpl = async (url, init) => {
    if (init?.method === 'POST') {
      nextToken += 1;
      return Response.json({ token: `submission-${nextToken}` }, { status: 201 });
    }
    const index = Number(new URL(url).pathname.split('/').at(-1).split('-').at(-1)) - 1;
    return Response.json(providerResults[index]);
  };
  await withServer({ env: { JUDGE0_URL: 'https://runner.example' }, fetchImpl }, async (base) => {
    const created = await fetch(`${base}/api/v1/runs`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        solutionCode: 'int main(){}',
        profiles: [{ name: 'mapping', cases: [1, 2, 3].map((n) => ({ n, input: '' })) }],
      }),
    });
    const { id } = await created.json();
    let run;
    for (let attempt = 0; attempt < 200; attempt += 1) {
      run = await (await fetch(`${base}/api/v1/runs/${id}`)).json();
      if (run.status === 'completed' || run.status === 'failed') break;
      await new Promise((resolve) => setTimeout(resolve, 20));
    }
    assert.equal(run.status, 'completed');
    assert.deepEqual(run.results[0].scaleResults.map((result) => result.verdict), ['tle', 'crash', 'memoryLimit']);
    assert.equal(run.results[0].scaleResults[2].errorMsg, 'Memory limit exceeded.');
  });
});
