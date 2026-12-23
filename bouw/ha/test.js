'use strict';

// Offline proef: node ha/test.js
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const script = path.join(__dirname,  'kuma-status.js');
const { evaluate, readStatus } = require(script);

const homeAssistant = { id: 1, name: 'Home Assistant', type: 'keyword', active: 1, status: 1, age: 10 };
const platform = { id: 2, name: 'EZ Thuis', type: 'keyword', active: 1, status: 1, age: 10 };

// Elke toestand van één monitor, met de verwachte uitkomst: up, down of unknown.
const states = [
  ['up', {}],
  ['up', { age: 0 }],
  ['up', { age: 150 }],
  ['down', { status: 0 }],
  ['down', { status: 0, age: 150 }],
  ['unknown', null], // ontbreekt
  ['unknown', { name: 'Anders' }],
  ['unknown', { type: 'http' }],
  ['unknown', { active: 0 }],
  ['unknown', { status: 2 }],
  ['unknown', { status: 3 }],
  ['unknown', { status: null }],
  ['unknown', { status: '1' }],
  ['unknown', { age: 150.1 }],
  ['unknown', { age: -0.1 }],
  ['unknown', { age: null }],
  ['unknown', { age: NaN }],
  ['unknown', { id: 3 }],
];

function expected(first, second) {
  if (first === 'unknown' || second === 'unknown') return 'unknown';
  if (first === 'up') return second === 'up' ? 'up' : 'platform_down';
  return second === 'up' ? 'ha_down' : 'both_down';
}

for (const [first, firstChange] of states) {
  for (const [second, secondChange] of states) {
    const rows = [];
    if (firstChange) rows.push({ ...homeAssistant, ...firstChange });
    if (secondChange) rows.push({ ...platform, ...secondChange });
    const want = expected(first, second);
    const label = JSON.stringify([firstChange, secondChange]);
    assert.equal(evaluate(rows), want, label);
    assert.equal(evaluate([...rows].reverse()), want, label);
  }
}

assert.equal(evaluate(undefined), 'unknown');
assert.equal(evaluate([]), 'unknown');
assert.equal(evaluate([null, platform]), 'unknown');
assert.equal(evaluate([homeAssistant, homeAssistant, platform]), 'unknown');

// Nagebootste sqlite-module om openen, lezen en sluiten te controleren.
function fakeSqlite({ openError, queryError, closeError, throwAt, rows = [homeAssistant, platform] } = {}) {
  const calls = { closed: 0 };
  const fail = (step) => {
    if (throwAt === step) throw new Error('geheim');
  };
  class Database {
    constructor(file, mode, callback) {
      fail('open');
      calls.file = file;
      calls.mode = mode;
      process.nextTick(callback, openError || null);
    }

    all(sql, callback) {
      fail('all');
      calls.sql = sql;
      process.nextTick(callback, queryError || null, rows);
    }

    close(callback) {
      calls.closed += 1;
      fail('close');
      process.nextTick(callback, closeError || null);
    }
  }
  return { calls, sqlite3: { Database, OPEN_READONLY: 1 } };
}

async function testReadStatus() {
  const good = fakeSqlite();
  assert.equal(await readStatus(good.sqlite3), 'up');
  assert.equal(good.calls.file, 'data/kuma.db');
  assert.equal(good.calls.mode, 1);
  assert.equal(good.calls.closed, 1);
  assert.match(good.calls.sql, /m\.active = 1/);
  assert.match(good.calls.sql, /m\.type = 'keyword'/);
  assert.match(good.calls.sql, /m\.id = 1 AND m\.name = 'Home Assistant'/);
  assert.match(good.calls.sql, /m\.id = 2 AND m\.name = 'EZ Thuis'/);
  assert.match(good.calls.sql, /julianday\('now'\) - julianday\(h\.time\)/);

  const error = new Error('geheim');
  const failures = [
    [{ openError: error }, 0],
    [{ queryError: error }, 1],
    [{ closeError: error }, 1],
    [{ throwAt: 'open' }, 0],
    [{ throwAt: 'all' }, 1],
    [{ throwAt: 'close' }, 1],
  ];
  for (const [options, closed] of failures) {
    const fake = fakeSqlite(options);
    assert.equal(await readStatus(fake.sqlite3), 'unknown', Object.keys(options)[0]);
    assert.equal(fake.calls.closed, closed, Object.keys(options)[0]);
  }
}

// Voert het script via stdin uit, zoals met docker exec -i.
function runStdin(moduleSource) {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'kuma-status-'));
  try {
    const target = path.join(directory, 'node_modules', '@louislam', 'sqlite3');
    fs.mkdirSync(target, { recursive: true });
    fs.writeFileSync(path.join(target, 'index.js'), moduleSource);
    const result = spawnSync(process.execPath, [], {
      cwd: directory,
      input: fs.readFileSync(script),
      encoding: 'utf8',
      timeout: 10000,
    });
    assert.equal(result.status, 0);
    assert.equal(result.stderr, '');
    return result.stdout;
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
}

function testStdin() {
  const rows = JSON.stringify([homeAssistant, { ...platform, status: 0 }]);
  const working = `
    exports.OPEN_READONLY = 1;
    exports.Database = class {
      constructor(file, mode, callback) { process.nextTick(callback, null); }
      all(sql, callback) { process.nextTick(callback, null, ${rows}); }
      close(callback) { process.nextTick(callback, null); }
    };
  `;
  assert.equal(runStdin(working), 'platform_down\n');
  assert.equal(runStdin("throw new Error('geheim');"), 'unknown\n');
}

testReadStatus()
  .then(() => {
    testStdin();
    console.log('OK kuma-status');
  })
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  });
