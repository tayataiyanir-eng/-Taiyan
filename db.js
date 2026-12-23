const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

function open(file = process.env.DB_FILE || path.join(__dirname, 'storage/taya.db')) {
  if (file !== ':memory:') fs.mkdirSync(path.dirname(file), { recursive: true });
  const db = new DatabaseSync(file);
  db.exec('PRAGMA foreign_keys = ON');
  db.exec(fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8'));
  return db;
}

function tx(db, work) {
  db.exec('BEGIN IMMEDIATE');
  try { const result = work(); db.exec('COMMIT'); return result; }
  catch (e) { db.exec('ROLLBACK'); throw e; }
}

function nextCode(db, date = new Date()) {
  const year = new Intl.DateTimeFormat('en-u-ca-persian', { year: 'numeric', timeZone: 'Asia/Tehran' })
    .formatToParts(date).find(p => p.type === 'year').value;
  const { last } = db.prepare('INSERT INTO counters VALUES(?,1) ON CONFLICT(year) DO UPDATE SET last=last+1 RETURNING last').get(Number(year));
  return `TY-${year}-${String(last).padStart(6, '0')}`;
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  return salt.toString('hex') + ':' + crypto.scryptSync(password, salt, 64).toString('hex');
}
function checkPassword(password, stored) {
  if (!stored || typeof stored !== 'string' || !stored.includes(':')) return false;
  const [salt, hash] = stored.split(':');
  if (!salt || !hash || salt.length !== 32 || hash.length !== 128) return false;
  try {
    const a = crypto.scryptSync(password, Buffer.from(salt, 'hex'), 64);
    const b = Buffer.from(hash, 'hex');
    if (a.length !== b.length) return false;
    return crypto.timingSafeEqual(a, b);
  } catch {
    return false;
  }
}

function ensureAdmin(db, phone, password) {
  if (db.prepare("SELECT 1 FROM users WHERE role='admin'").get()) return false;
  phone = String(phone || '').replace(/[۰-۹٠-٩]/g, c => c.charCodeAt(0) & 15).replace(/\D/g, '').replace(/^(0098|98)?(?=9\d{9}$)/, '0');
  const problems = [];
  if (!phone) problems.push('ADMIN_PHONE is MISSING');
  else if (!/^09\d{9}$/.test(phone)) problems.push(`ADMIN_PHONE is WRONG: ${phone.length} digits (need 11, starting with 09)`);
  if (!password) problems.push('ADMIN_PASSWORD is MISSING');
  else if (password.length < 10) problems.push(`ADMIN_PASSWORD is TOO SHORT: ${password.length} characters (need 10)`);
  if (problems.length) throw new Error(problems.join(' | '));
  db.prepare("INSERT INTO users(phone,password_hash,role) VALUES(?,?,'admin')").run(phone, hashPassword(password));
  return true;
}

module.exports = { open, tx, nextCode, hashPassword, checkPassword, ensureAdmin };

if (require.main === module) {
  ensureAdmin(open(), process.env.ADMIN_PHONE, process.env.ADMIN_PASSWORD);
  console.log('پایگاه داده آماده است');
}
