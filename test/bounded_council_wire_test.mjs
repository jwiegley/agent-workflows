// Exercise pinned and bounded dispatch through Pi's real provider transports.
// The only network permitted is a private loopback 503 fixture. The token below
// is fabricated in memory and is neither a real credential nor printed.
import assert from 'node:assert/strict';
import http from 'node:http';
import { createRequire } from 'node:module';
import * as zlib from 'node:zlib';
import { isAbsolute, join } from 'node:path';

const [pi, source, bounded] = process.argv.slice(2);
assert.ok([pi, source, bounded].every(path => typeof path === 'string' && isAbsolute(path)));
const requirePi = createRequire(join(pi, 'package.json'));
const jiti = requirePi('jiti').createJiti(join(pi, 'dist', 'cli.js'), {
  fsCache: false,
  alias: { '@earendil-works/pi-ai/compat': join(pi, 'node_modules/@earendil-works/pi-ai/dist/compat.js') },
});
let posts = 0, websockets = 0, validBodies = 0, nonFixtureFetches = 0;
const server = http.createServer(async (request, response) => {
  posts += 1;
  try {
    const chunks = [];
    for await (const chunk of request) chunks.push(chunk);
    let bytes = Buffer.concat(chunks);
    if (request.headers['content-encoding'] === 'zstd') bytes = zlib.zstdDecompressSync(bytes);
    const body = JSON.parse(bytes.toString('utf8'));
    if (model.api === 'openai-codex-responses') {
      assert.equal(body.model, 'fixture-model');
      assert.equal(body.max_output_tokens, 15000);
      assert.equal(body.temperature, 0.2);
      assert.equal(body.store, false);
    } else if (model.api === 'google-generative-ai') {
      assert.ok(request.url.includes('fixture-model'));
      assert.equal(body.generationConfig.maxOutputTokens, 15000);
      assert.equal(body.generationConfig.temperature, 0.2);
    } else {
      assert.equal(body.model, 'fixture-model');
      assert.equal(body.max_tokens ?? body.max_completion_tokens, 15000);
      assert.equal(body.temperature, 0.2);
    }
    validBodies += 1;
  } catch {
    response.writeHead(400);
    return response.end('bad fixture request');
  }
  response.writeHead(503, { 'content-type': 'application/json' });
  response.end('{"error":{"message":"offline fixture"}}');
});
await new Promise((resolve, reject) => server.once('error', reject).listen(0, '127.0.0.1', resolve));
const port = server.address().port;
const originalFetch = globalThis.fetch;
const OriginalWebSocket = globalThis.WebSocket;
globalThis.fetch = (url, options) => {
  const address = new URL(url);
  if (address.protocol !== 'http:' || address.hostname !== '127.0.0.1' || Number(address.port) !== port) {
    nonFixtureFetches += 1;
    throw new Error('Test forbids non-fixture network');
  }
  return originalFetch(url, options);
};
globalThis.WebSocket = class DeniedFixtureWebSocket {
  constructor() { websockets += 1; throw new Error('offline WebSocket fixture refused'); }
};
const tokenPayload = Buffer.from(JSON.stringify({ 'https://api.openai.com/auth': { chatgpt_account_id: 'fixture' } })).toString('base64url');
const token = `fixture.${tokenPayload}.fixture`;
let model;
function candidate(provider, api) {
  return {
    provider, id: 'fixture-model', name: 'fixture', api,
    baseUrl: `http://127.0.0.1:${port}/backend-api`, reasoning: false, input: ['text'],
    contextWindow: 128000, maxTokens: 16384, cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
  };
}
const registry = {
  getAll: () => [model],
  find: (provider, id) => provider === model.provider && id === model.id ? model : undefined,
  getApiKeyAndHeaders: async () => ({ ok: true, apiKey: token, headers: {} }),
};
async function exercise(directory, selected) {
  model = selected;
  posts = 0;
  websockets = 0;
  validBodies = 0;
  const { callModelViaDispatch } = await jiti.import(join(directory, 'providerDispatch.ts'));
  await assert.rejects(callModelViaDispatch({ rawId: `${model.provider}/${model.id}`,
    systemPrompt: 'Offline fixture only.', userPrompt: 'Offline fixture only.', modelRegistry: registry }));
  return { posts, websockets, validBodies };
}
try {
  const codex = candidate('codex-work', 'openai-codex-responses');
  const original = await exercise(source, codex);
  const guarded = await exercise(bounded, codex);
  const google = await exercise(bounded, candidate('google-p', 'google-generative-ai'));
  const openrouter = await exercise(bounded, candidate('openrouter-p', 'openai-completions'));
  assert.deepEqual(original, { posts: 1, websockets: 1, validBodies: 1 }, 'unmodified control must exercise the positive fallback check');
  const single = { posts: 1, websockets: 0, validBodies: 1 };
  assert.deepEqual(guarded, single, 'bounded Codex must make one SSE request with no retry');
  assert.deepEqual(google, single, 'bounded Google must make one request with no retry');
  assert.deepEqual(openrouter, single, 'bounded OpenRouter must make one request with no retry');
  assert.equal(nonFixtureFetches, 0, 'test attempted a non-fixture fetch');
  console.log(JSON.stringify({ original, guarded, google, openrouter, nonFixtureFetches }));
} finally {
  globalThis.fetch = originalFetch;
  globalThis.WebSocket = OriginalWebSocket;
  await new Promise(resolve => server.close(resolve));
}
