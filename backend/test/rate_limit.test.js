process.env.NODE_ENV = 'test';
process.env.CARE_ALERT_API_KEY = 'test-api-key';
process.env.RATE_LIMIT_MAX = '2';

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { app } = require('../server');

let server;
let baseUrl;

before(async () => {
  await new Promise((resolve) => {
    server = app.listen(0, () => {
      const { port } = server.address();
      baseUrl = `http://127.0.0.1:${port}`;
      resolve();
    });
  });
});

after(async () => {
  await new Promise((resolve) => server.close(resolve));
});

test('rate limiting blocks extra API requests', async () => {
  const headers = {
    'Content-Type': 'application/json',
    'X-API-Key': 'test-api-key',
  };
  const body = JSON.stringify({ staff_id: 'vet-rate' });
  const first = await fetch(baseUrl + '/api/tokens', { method: 'DELETE', headers, body });
  const second = await fetch(baseUrl + '/api/tokens', { method: 'DELETE', headers, body });
  const third = await fetch(baseUrl + '/api/tokens', { method: 'DELETE', headers, body });
  assert.equal(first.status, 200);
  assert.equal(second.status, 200);
  assert.equal(third.status, 429);
});
