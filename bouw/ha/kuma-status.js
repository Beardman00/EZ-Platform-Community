'use strict';

// Leest de Kuma-status en schrijft uitsluitend één statuswoord naar stdout.
// Aanroep: docker compose exec -T kuma node < kuma-status.js

const MONITORS = [
  { id: 1, name: 'Home Assistant' },
  { id: 2, name: 'EZ Thuis' },
];
const MAX_AGE_SECONDS = 150;

// Eén opdracht voor beide monitoren, zodat ze uit dezelfde momentopname komen.
// SQLite bewaart de tijd in UTC en julianday('now') is ook UTC.
const QUERY = `
  SELECT m.id, m.name, m.type, m.active, h.status,
         (julianday('now') - julianday(h.time)) * 86400.0 AS age
  FROM monitor AS m
  JOIN heartbeat AS h ON h.id = (
    SELECT id FROM heartbeat
    WHERE monitor_id = m.id
    ORDER BY time DESC, id DESC
    LIMIT 1
  )
  WHERE m.active = 1
    AND m.type = 'keyword'
    AND ((m.id = 1 AND m.name = 'Home Assistant')
      OR (m.id = 2 AND m.name = 'EZ Thuis'))
`;

// Geeft true (bereikbaar), false (storing) of null (niet vast te stellen).
function monitorUp(rows, { id, name }) {
  const matches = rows.filter((row) => row && row.id === id);
  if (matches.length !== 1) return null;
  const [row] = matches;
  if (row.name !== name || row.type !== 'keyword' || row.active !== 1) return null;
  if (!Number.isFinite(row.age) || row.age < 0 || row.age > MAX_AGE_SECONDS) return null;
  if (row.status === 1) return true;
  if (row.status === 0) return false;
  return null;
}

function evaluate(rows) {
  if (!Array.isArray(rows)) return 'unknown';
  const [homeAssistant, platform] = MONITORS.map((monitor) => monitorUp(rows, monitor));
  if (homeAssistant === null || platform === null) return 'unknown';
  if (homeAssistant && platform) return 'up';
  if (homeAssistant) return 'platform_down';
  if (platform) return 'ha_down';
  return 'both_down';
}

// Wordt altijd vervuld met een statuswoord en geeft nooit een foutmelding door.
function readStatus(sqlite3) {
  return new Promise((resolve) => {
    try {
      const db = new sqlite3.Database('data/kuma.db', sqlite3.OPEN_READONLY, (openError) => {
        if (openError) {
          resolve('unknown');
          return;
        }
        const finish = (status) => {
          try {
            db.close((closeError) => resolve(closeError ? 'unknown' : status));
          } catch {
            resolve('unknown');
          }
        };
        try {
          db.all(QUERY, (queryError, rows) => finish(queryError ? 'unknown' : evaluate(rows)));
        } catch {
          finish('unknown');
        }
      });
    } catch {
      resolve('unknown');
    }
  });
}

async function main() {
  let status = 'unknown';
  try {
    status = await readStatus(require('@louislam/sqlite3'));
  } catch {
    // Geen details tonen: die kunnen gegevens uit de database bevatten.
  }
  process.stdout.write(`${status}\n`);
}

module.exports = { evaluate, readStatus };

// Via stdin is require.main niet gezet en heet de module '[stdin]'.
if (require.main === module || module.id === '[stdin]') main();
