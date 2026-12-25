process.env.NODE_ENV = 'test';
process.env.CARE_ALERT_API_KEY = process.env.CARE_ALERT_API_KEY || 'test-api-key';

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const { app } = require('../server');
const { DATA_FILE } = require('../store');

const API_KEY = process.env.CARE_ALERT_API_KEY;

let server;
let baseUrl;

before(async () => {
  if (fs.existsSync(DATA_FILE)) fs.unlinkSync(DATA_FILE);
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
  if (fs.existsSync(DATA_FILE)) fs.unlinkSync(DATA_FILE);
});

async function post(url, body, headers = {}) {
  const response = await fetch(baseUrl + url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-API-Key': API_KEY,
      ...headers,
    },
    body: JSON.stringify(body),
  });
  const json = await response.json();
  return { status: response.status, json };
}

test('sync insert is idempotent for the same request id', async () => {
  const payload = {
    request_id: 'req-1',
    entity_type: 'animals',
    entity_id: 'animal-1',
    operation: 'insert',
    base_version: 0,
    payload: { id: 'animal-1', name: 'Milo', version: 1, is_deleted: 0 },
  };
  const first = await post('/api/sync', payload, { 'Idempotency-Key': 'req-1' });
  const second = await post('/api/sync', payload, { 'Idempotency-Key': 'req-1' });
  assert.equal(first.status, 201);
  assert.equal(second.status, 200);
  assert.equal(second.json.duplicate, true);
});

test('sync update with a stale version returns a conflict', async () => {
  const conflict = await post('/api/sync', {
    request_id: 'req-2',
    entity_type: 'animals',
    entity_id: 'animal-1',
    operation: 'update',
    base_version: 0,
    payload: { id: 'animal-1', name: 'Milo 2', version: 2 },
  });
  assert.equal(conflict.status, 409);
  assert.equal(conflict.json.error, 'conflict');
});

test('duplicate alert events are ignored', async () => {
  await post('/api/tokens', { staff_id: 'vet-1', token: 'fake-token' });
  await post('/api/assignments', { animal_id: 'animal-1', staff_id: 'vet-1' });
  const body = {
    animal_id: 'animal-1',
    enclosure: 'Kennel A',
    detected_at: '2026-12-22T10:00:00Z',
    event_id: 'evt-100',
  };
  const first = await post('/api/alerts', body);
  const second = await post('/api/alerts', body);
  assert.equal(first.status, 201);
  assert.equal(second.status, 200);
  assert.equal(second.json.duplicate, true);
});

test('API routes reject a missing or wrong API key', async () => {
  const missing = await fetch(baseUrl + '/api/sync', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ request_id: 'x' }),
  });
  assert.equal(missing.status, 401);

  const wrong = await post('/api/alerts', {
    animal_id: 'animal-1',
    enclosure: 'A1',
    detected_at: '2026-12-22T10:00:00Z',
  }, { 'X-API-Key': 'wrong-key' });
  assert.equal(wrong.status, 401);
});

test('invalid alert and sync payloads are rejected', async () => {
  const badAlert = await post('/api/alerts', { animal_id: 'animal-1' });
  assert.equal(badAlert.status, 400);

  const badSync = await post('/api/sync', {
    request_id: 'req-bad',
    entity_type: 'not_a_table',
    entity_id: 'animal-1',
    operation: 'insert',
    payload: { id: 'animal-1' },
  });
  assert.equal(badSync.status, 400);
});

test('health stays available without an API key', async () => {
  const response = await fetch(baseUrl + '/health');
  const json = await response.json();
  assert.equal(response.status, 200);
  assert.equal(json.ok, true);
});
