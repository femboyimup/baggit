require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const { readDb, writeDb, withDbLock } = require('./db');

const app = express();
app.disable('x-powered-by');

const IS_PROD = process.env.NODE_ENV === 'production';
const PORT = Number(process.env.PORT) || 8080;
const HOST = process.env.HOST || '0.0.0.0';
const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || '30d';

if (IS_PROD && !process.env.JWT_SECRET) {
  console.error('FATAL: JWT_SECRET wajib diatur saat NODE_ENV=production.');
  process.exit(1);
}

const JWT_SECRET = process.env.JWT_SECRET || crypto.randomBytes(32).toString('hex');
if (!process.env.JWT_SECRET) {
  console.warn('PERINGATAN: JWT_SECRET belum diatur. Menggunakan secret acak sementara.');
}

const allowedOrigins = (process.env.ALLOWED_ORIGINS || '')
  .split(',')
  .map((o) => o.trim())
  .filter(Boolean);

app.use(helmet());
app.use(
  cors({
    origin(origin, callback) {
      if (!origin || allowedOrigins.length === 0) {
        if (origin && IS_PROD && allowedOrigins.length === 0) {
          return callback(new Error('Origin tidak diizinkan oleh kebijakan CORS.'));
        }
        return callback(null, true);
      }
      if (allowedOrigins.includes(origin)) {
        return callback(null, true);
      }
      return callback(new Error('Origin tidak diizinkan oleh kebijakan CORS.'));
    },
  })
);
app.use(express.json({ limit: '5mb' }));

const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 300,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Terlalu banyak permintaan. Coba lagi nanti.' },
});

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 25,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Terlalu banyak percobaan login/daftar. Coba lagi dalam 15 menit.' },
});

app.use('/api/', apiLimiter);
app.use('/api/auth/login', authLimiter);
app.use('/api/auth/register', authLimiter);

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const MAX_AVATAR_BASE64_LENGTH = 420_000;

function isValidAvatarBase64(val) {
  if (val === null) return true;
  if (typeof val !== 'string') return false;
  if (val.length === 0) return true;
  if (val.length > MAX_AVATAR_BASE64_LENGTH) return false;
  return /^[A-Za-z0-9+/=\r\n]+$/.test(val);
}

function isValidLuggageArray(luggages) {
  if (!Array.isArray(luggages) || luggages.length > 200) return false;
  return luggages.every(
    (item) =>
      item &&
      typeof item === 'object' &&
      typeof item.id === 'string' &&
      typeof item.name === 'string' &&
      typeof item.gpsCode === 'string'
  );
}

function signUserToken(user) {
  return jwt.sign({ sub: user.id, email: user.email, name: user.name }, JWT_SECRET, {
    expiresIn: JWT_EXPIRES_IN,
  });
}

function sanitizeUser(user) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    avatarBase64: user.avatarBase64 || null,
  };
}

function authenticateToken(req, res, next) {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : null;
  if (!token) {
    return res.status(401).json({ message: 'Token autentikasi tidak ditemukan.' });
  }
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    const db = readDb();
    if (!db.users.some((u) => u.id === decoded.sub)) {
      return res.status(401).json({ message: 'Akun tidak lagi tersedia.' });
    }
    req.user = decoded;
    return next();
  } catch (_) {
    return res.status(401).json({ message: 'Sesi login tidak valid atau telah kedaluwarsa.' });
  }
}

app.get('/api/health', (_req, res) => {
  res.json({ status: 'ok', service: 'Baggit Backend API', timestamp: new Date().toISOString() });
});

app.post('/api/auth/register', async (req, res) => {
  try {
    const name = String(req.body?.name || '').trim();
    const email = String(req.body?.email || '').trim().toLowerCase();
    const password = String(req.body?.password || '');
    if (name.length < 2) return res.status(400).json({ message: 'Nama minimal 2 karakter.' });
    if (!EMAIL_REGEX.test(email)) return res.status(400).json({ message: 'Format email tidak valid.' });
    if (password.length < 6) return res.status(400).json({ message: 'Kata sandi minimal 6 karakter.' });

    const passwordHash = await bcrypt.hash(password, 10);
    const outcome = await withDbLock(() => {
      const db = readDb();
      if (db.users.find((u) => u.email === email)) return { conflict: true };
      const newUser = {
        id: crypto.randomUUID(),
        name,
        email,
        avatarBase64: null,
        passwordHash,
        createdAt: new Date().toISOString(),
      };
      db.users.push(newUser);
      writeDb(db);
      return { conflict: false, user: newUser };
    });

    if (outcome.conflict) return res.status(409).json({ message: 'Email sudah terdaftar. Silakan login.' });
    const token = signUserToken(outcome.user);
    return res.status(201).json({ message: 'Registrasi berhasil.', token, user: sanitizeUser(outcome.user) });
  } catch (err) {
    console.error('Register error:', err);
    return res.status(500).json({ message: 'Terjadi kesalahan pada server.' });
  }
});

app.post('/api/auth/login', async (req, res) => {
  try {
    const email = String(req.body?.email || '').trim().toLowerCase();
    const password = String(req.body?.password || '');
    if (!EMAIL_REGEX.test(email) || !password) {
      return res.status(400).json({ message: 'Email dan kata sandi wajib diisi.' });
    }
    const db = readDb();
    const user = db.users.find((u) => u.email === email);
    if (!user || !(await bcrypt.compare(password, user.passwordHash))) {
      return res.status(401).json({ message: 'Email atau kata sandi salah.' });
    }
    const token = signUserToken(user);
    const userBackup = db.backups[user.id] || null;
    return res.json({
      message: 'Login berhasil.',
      token,
      user: sanitizeUser(user),
      hasBackup: Boolean(userBackup),
      lastBackupAt: userBackup?.serverSavedAt || null,
    });
  } catch (err) {
    console.error('Login error:', err);
    return res.status(500).json({ message: 'Terjadi kesalahan pada server.' });
  }
});

app.get('/api/auth/me', authenticateToken, (req, res) => {
  const db = readDb();
  const user = db.users.find((u) => u.id === req.user.sub);
  if (!user) return res.status(404).json({ message: 'Pengguna tidak ditemukan.' });
  return res.json({ user: sanitizeUser(user) });
});

app.put('/api/auth/profile', authenticateToken, async (req, res) => {
  try {
    const name = String(req.body?.name || '').trim();
    const hasAvatar = Object.prototype.hasOwnProperty.call(req.body || {}, 'avatarBase64');
    const avatarBase64 = req.body?.avatarBase64;
    if (name.length < 2) return res.status(400).json({ message: 'Nama minimal 2 karakter.' });
    if (hasAvatar && !isValidAvatarBase64(avatarBase64)) {
      return res.status(400).json({ message: 'Format atau ukuran foto profil tidak valid (maks. 300 KB).' });
    }
    const updatedUser = await withDbLock(() => {
      const db = readDb();
      const idx = db.users.findIndex((u) => u.id === req.user.sub);
      if (idx === -1) return null;
      db.users[idx].name = name;
      if (hasAvatar) db.users[idx].avatarBase64 = avatarBase64 === '' ? null : avatarBase64;
      writeDb(db);
      return db.users[idx];
    });
    if (!updatedUser) return res.status(404).json({ message: 'Pengguna tidak ditemukan.' });
    return res.json({ message: 'Profil berhasil diperbarui.', user: sanitizeUser(updatedUser) });
  } catch (err) {
    console.error('Profile update error:', err);
    return res.status(500).json({ message: 'Gagal memperbarui profil.' });
  }
});

app.get('/api/backup', authenticateToken, (req, res) => {
  const db = readDb();
  const backup = db.backups[req.user.sub] || null;
  return res.json({
    message: backup ? 'Data cadangan ditemukan.' : 'Belum ada data cadangan.',
    backup,
  });
});

async function handleSaveBackup(req, res) {
  try {
    const { selectedLuggageId, luggages, preferences, clientUpdatedAt } = req.body || {};
    if (!isValidLuggageArray(luggages)) {
      return res.status(400).json({ message: 'Format data koper tidak valid.' });
    }
    const record = await withDbLock(() => {
      const db = readDb();
      const saved = {
        userId: req.user.sub,
        selectedLuggageId: typeof selectedLuggageId === 'string' ? selectedLuggageId : null,
        luggages,
        preferences: preferences && typeof preferences === 'object' ? preferences : {},
        clientUpdatedAt: typeof clientUpdatedAt === 'string' ? clientUpdatedAt : new Date().toISOString(),
        serverSavedAt: new Date().toISOString(),
      };
      db.backups[req.user.sub] = saved;
      writeDb(db);
      return saved;
    });
    return res.json({
      message: `Berhasil mencadangkan ${luggages.length} koper ke server.`,
      serverSavedAt: record.serverSavedAt,
      luggageCount: luggages.length,
    });
  } catch (err) {
    console.error('Save backup error:', err);
    return res.status(500).json({ message: 'Gagal menyimpan backup ke server.' });
  }
}

app.post('/api/backup', authenticateToken, handleSaveBackup);
app.put('/api/backup', authenticateToken, handleSaveBackup);

app.use((err, _req, res, _next) => {
  if (err?.type === 'entity.parse.failed') return res.status(400).json({ message: 'Payload JSON tidak valid.' });
  console.error('Unhandled error:', err);
  return res.status(500).json({ message: 'Terjadi kesalahan internal server.' });
});

const server = app.listen(PORT, HOST, () => {
  console.log(`Baggit Backend API berjalan di http://${HOST}:${PORT}`);
});
process.on('SIGTERM', () => server.close(() => process.exit(0)));
process.on('SIGINT', () => server.close(() => process.exit(0)));
