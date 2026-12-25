const ENTITY_TYPES = ['staff', 'animals', 'care_logs', 'incidents', 'animal_assignments'];
const OPERATIONS = ['insert', 'update', 'delete'];

function isNonEmptyString(value, max = 200) {
  return typeof value === 'string' && value.trim().length > 0 && value.trim().length <= max;
}

function isPlainObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function tokensBody(body) {
  if (!isPlainObject(body)) return 'Request body must be a JSON object';
  if (!isNonEmptyString(body.staff_id, 80)) return 'staff_id is required';
  if (!isNonEmptyString(body.token, 4096)) return 'token is required';
  return null;
}

function deleteTokenBody(body) {
  if (!isPlainObject(body)) return 'Request body must be a JSON object';
  if (!isNonEmptyString(body.staff_id, 80)) return 'staff_id is required';
  return null;
}

function syncBody(body, requestId) {
  if (!isPlainObject(body)) return 'Request body must be a JSON object';
  if (!isNonEmptyString(requestId, 80)) return 'request_id is required';
  if (!ENTITY_TYPES.includes(body.entity_type)) return 'entity_type is invalid';
  if (!isNonEmptyString(body.entity_id, 80)) return 'entity_id is required';
  if (!OPERATIONS.includes(body.operation)) return 'operation is invalid';
  if (!isPlainObject(body.payload)) return 'payload must be an object';
  if (body.base_version !== undefined && !Number.isFinite(Number(body.base_version))) {
    return 'base_version must be a number';
  }
  return null;
}

function assignmentBody(body) {
  if (!isPlainObject(body)) return 'Request body must be a JSON object';
  if (!isNonEmptyString(body.animal_id, 80)) return 'animal_id is required';
  if (!isNonEmptyString(body.staff_id, 80)) return 'staff_id is required';
  return null;
}

function alertBody(body) {
  if (!isPlainObject(body)) return 'Request body must be a JSON object';
  if (!isNonEmptyString(body.animal_id, 80)) return 'animal_id is required';
  if (!isNonEmptyString(body.enclosure, 80)) return 'enclosure is required';
  if (!isNonEmptyString(body.detected_at, 40)) return 'detected_at is required';
  if (Number.isNaN(Date.parse(body.detected_at))) return 'detected_at must be a valid date';
  if (body.event_id !== undefined && !isNonEmptyString(String(body.event_id), 120)) {
    return 'event_id is invalid';
  }
  if (body.description !== undefined && String(body.description).length > 500) {
    return 'description is too long';
  }
  return null;
}

module.exports = {
  ENTITY_TYPES,
  tokensBody,
  deleteTokenBody,
  syncBody,
  assignmentBody,
  alertBody,
};
