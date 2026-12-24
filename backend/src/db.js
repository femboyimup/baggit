const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const DATA_DIR = process.env.DATA_DIR
  ? path.resolve(process.env.DATA_DIR)
  : path.join(__dirname, '..', 'data');

const DB_FILE = path.join(DATA_DIR, 'baggit_db.json');
let lockChain = Promise.resolve();

function ensureStorage() {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
  if (!fs.existsSync(DB_FILE)) {
    const initialState = { users: [], backups: {} };
    fs.writeFileSync(DB_FILE, JSON.stringify(initialState, null, 2), 'utf8');
  }
}

function readDb() {
  ensureStorage();
  try {
    const raw = fs.readFileSync(DB_FILE, 'utf8');
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object') {
      throw new Error('Struktur DB tidak valid');
    }
    return {
      users: Array.isArray(parsed.users) ? parsed.users : [],
      backups: parsed.backups && typeof parsed.backups === 'object' ? parsed.backups : {},
    };
  } catch (err) {
    console.error('Gagal membaca DB JSON:', err);
    throw new Error('Penyimpanan database tidak dapat dibaca.');
  }
}

function writeDb(data) {
  ensureStorage();
  const suffix = `${process.pid}.${Date.now()}.${crypto.randomBytes(4).toString('hex')}`;
  const tempFile = `${DB_FILE}.${suffix}.tmp`;
  fs.writeFileSync(tempFile, JSON.stringify(data, null, 2), 'utf8');
  fs.renameSync(tempFile, DB_FILE);
}

function withDbLock(fn) {
  const next = lockChain.then(() => fn());
  lockChain = next.catch(() => {});
  return next;
}

module.exports = { readDb, writeDb, withDbLock, DB_FILE };
