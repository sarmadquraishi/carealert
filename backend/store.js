const fs = require('fs');
const path = require('path');

// Simple JSON file store so the student project does not need a second database engine.
const DATA_FILE = path.join(__dirname, 'data.json');

function emptyStore() {
  return {
    staff: {},
    animals: {},
    care_logs: {},
    incidents: {},
    animal_assignments: {},
    tokens: {},
    processedRequests: {},
    processedEvents: {},
  };
}

function load() {
  if (!fs.existsSync(DATA_FILE)) {
    return emptyStore();
  }
  return { ...emptyStore(), ...JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')) };
}

function save(store) {
  fs.writeFileSync(DATA_FILE, JSON.stringify(store, null, 2));
}

module.exports = { load, save, emptyStore, DATA_FILE };
