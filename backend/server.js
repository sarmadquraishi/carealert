const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');
const { rateLimit } = require('express-rate-limit');
const { v4: uuidv4 } = require('uuid');
const { load, save } = require('./store');
const {
  tokensBody,
  deleteTokenBody,
  syncBody,
  assignmentBody,
  alertBody,
} = require('./validate');

require('dotenv').config({ path: path.join(__dirname, '.env'), quiet: true });

const app = express();
app.use(cors());
app.use(express.json({ limit: '32kb' }));

const PORT = process.env.PORT || 3000;
const KEY_PATH = path.join(__dirname, 'serviceAccountKey.json');
const API_KEY = process.env.CARE_ALERT_API_KEY || '';

if (!API_KEY) {
  console.log('CARE_ALERT_API_KEY is missing. Copy backend/.env.example to backend/.env and set a key.');
}

const apiLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: Number(process.env.RATE_LIMIT_MAX) || (process.env.NODE_ENV === 'test' ? 1000 : 60),
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many requests. Please wait and try again.' },
});

function requireApiKey(req, res, next) {
  if (!API_KEY) {
    return res.status(500).json({ error: 'Server API key is not configured' });
  }
  const provided = req.header('X-API-Key') || req.header('Authorization')?.replace(/^Bearer\s+/i, '');
  if (!provided || provided !== API_KEY) {
    return res.status(401).json({ error: 'Invalid or missing API key' });
  }
  next();
}

app.use('/api', apiLimiter, requireApiKey);

let messaging = null;
try {
  if (fs.existsSync(KEY_PATH)) {
    const admin = require('firebase-admin');
    admin.initializeApp({
      credential: admin.credential.cert(require(KEY_PATH)),
    });
    messaging = admin.messaging();
    console.log('Firebase Admin started with serviceAccountKey.json');
  } else {
    console.log('serviceAccountKey.json not found. Alerts will be stored, but FCM send is skipped.');
  }
} catch (error) {
  console.log('Firebase Admin could not start:', error.message);
}

function tableFor(type) {
  const allowed = ['staff', 'animals', 'care_logs', 'incidents', 'animal_assignments'];
  if (!allowed.includes(type)) return null;
  return type;
}

app.get('/health', (_req, res) => {
  res.json({ ok: true, firebase: Boolean(messaging) });
});

// Phone sends its FCM token after login.
app.post('/api/tokens', (req, res) => {
  const invalid = tokensBody(req.body);
  if (invalid) {
    return res.status(400).json({ error: invalid });
  }
  const { staff_id: staffId, token } = req.body;
  const store = load();
  store.tokens[staffId] = token;
  if (!store.staff[staffId]) {
    store.staff[staffId] = { id: staffId, role: 'vet', version: 1, is_deleted: 0 };
  }
  save(store);
  res.json({ ok: true });
});

// Logout removes the token so a signed-out phone does not keep getting alerts.
app.delete('/api/tokens', (req, res) => {
  const invalid = deleteTokenBody(req.body);
  if (invalid) {
    return res.status(400).json({ error: invalid });
  }
  const { staff_id: staffId } = req.body;
  const store = load();
  delete store.tokens[staffId];
  save(store);
  res.json({ ok: true });
});

// Offline changes are posted here. The same request_id is ignored the second time.
app.post('/api/sync', (req, res) => {
  const requestId = req.header('Idempotency-Key') || req.body.request_id;
  const invalid = syncBody(req.body || {}, requestId);
  if (invalid) {
    return res.status(400).json({ error: invalid });
  }
  const { entity_type: entityType, entity_id: entityId, operation, base_version: baseVersion, payload } = req.body;
  const table = tableFor(entityType);

  const store = load();
  if (store.processedRequests[requestId]) {
    return res.json({ ok: true, duplicate: true, record: store.processedRequests[requestId] });
  }

  const current = store[table][entityId];

  if (operation === 'insert') {
    if (current) {
      store.processedRequests[requestId] = current;
      save(store);
      return res.json({ ok: true, duplicate: true, record: current });
    }
    const record = { ...payload, id: entityId, version: payload.version || 1 };
    store[table][entityId] = record;
    store.processedRequests[requestId] = record;
    save(store);
    return res.status(201).json({ ok: true, record });
  }

  if (!current) {
    const record = { ...payload, id: entityId, version: payload.version || 1 };
    store[table][entityId] = record;
    store.processedRequests[requestId] = record;
    save(store);
    return res.status(201).json({ ok: true, record });
  }

  // Version check: if the server copy is newer, do not overwrite it.
  if (Number(current.version) !== Number(baseVersion)) {
    return res.status(409).json({
      error: 'conflict',
      server_record: current,
    });
  }

  const next = {
    ...current,
    ...payload,
    id: entityId,
    version: Number(current.version) + 1,
  };
  if (operation === 'delete') {
    next.is_deleted = 1;
  }
  store[table][entityId] = next;
  store.processedRequests[requestId] = next;
  save(store);
  res.json({ ok: true, record: next });
});

app.post('/api/assignments', (req, res) => {
  const invalid = assignmentBody(req.body);
  if (invalid) {
    return res.status(400).json({ error: invalid });
  }
  const { animal_id: animalId, staff_id: staffId } = req.body;
  const store = load();
  const id = uuidv4();
  store.animal_assignments[id] = {
    id,
    animal_id: animalId,
    staff_id: staffId,
    version: 1,
    is_deleted: 0,
  };
  if (!store.staff[staffId]) {
    store.staff[staffId] = { id: staffId, role: 'vet', version: 1, is_deleted: 0 };
  }
  save(store);
  res.status(201).json({ ok: true, id });
});

// Monitoring device posts animal ID, enclosure, and detection time.
app.post('/api/alerts', async (req, res) => {
  const invalid = alertBody(req.body);
  if (invalid) {
    return res.status(400).json({ error: invalid });
  }
  const {
    animal_id: animalId,
    enclosure,
    detected_at: detectedAt,
    event_id: eventId,
    description,
  } = req.body;

  const store = load();
  const eventKey = eventId || `${animalId}|${detectedAt}`;
  if (store.processedEvents[eventKey]) {
    return res.json({
      ok: true,
      duplicate: true,
      incident: store.processedEvents[eventKey],
    });
  }

  const incident = {
    id: uuidv4(),
    animal_id: animalId,
    enclosure,
    detected_at: detectedAt,
    description: description || 'Abnormal condition detected',
    event_key: eventKey,
    version: 1,
    is_deleted: 0,
  };
  store.incidents[incident.id] = incident;
  store.processedEvents[eventKey] = incident;

  const assignedStaffIds = Object.values(store.animal_assignments)
    .filter((row) => row.animal_id === animalId && !row.is_deleted)
    .map((row) => row.staff_id);

  const tokens = assignedStaffIds
    .map((staffId) => ({ staffId, token: store.tokens[staffId] }))
    .filter((row) => row.token);

  const sendResults = [];
  for (const row of tokens) {
    if (!messaging) {
      sendResults.push({ staff_id: row.staffId, skipped: true, reason: 'FCM not configured' });
      continue;
    }
    try {
      await messaging.send({
        token: row.token,
        notification: {
          title: 'CareAlert emergency',
          body: `Animal ${animalId} in ${enclosure} needs attention`,
        },
        data: {
          incident_id: incident.id,
          animal_id: String(animalId),
          enclosure: String(enclosure),
          detected_at: String(detectedAt),
          event_key: eventKey,
          description: incident.description,
        },
      });
      sendResults.push({ staff_id: row.staffId, sent: true });
    } catch (error) {
      const code = error.code || error.errorInfo?.code || '';
      const invalidToken =
        code.includes('registration-token-not-registered') ||
        code.includes('invalid-registration-token') ||
        code.includes('invalid-argument');
      if (invalidToken) {
        delete store.tokens[row.staffId];
      }
      sendResults.push({
        staff_id: row.staffId,
        sent: false,
        removed_invalid_token: invalidToken,
        error: error.message,
      });
    }
  }

  save(store);
  res.status(201).json({
    ok: true,
    incident,
    assigned_vets: assignedStaffIds,
    send_results: sendResults,
  });
});

if (require.main === module) {
  if (!API_KEY) {
    console.error('Refusing to start without CARE_ALERT_API_KEY in backend/.env');
    process.exit(1);
  }
  app.listen(PORT, () => {
    console.log(`CareAlert backend listening on port ${PORT}`);
  });
}

module.exports = { app };
