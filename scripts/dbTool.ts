// Usage: tsx --env-file=.env.cloud scripts/dbTool.ts <migrate|verify>
// migrate: applies ../database/schema.sql (idempotent). verify: read-only health report.
// Uses the same TLS settings as the API (DB_SSL_CA). Never prints credentials.
import { readFileSync } from 'node:fs';
import mysql from 'mysql2/promise';
import { loadEnv } from '../src/config/env.js';
import { resolveCa } from '../src/config/ssl.js';

const env = loadEnv();
const cmd = process.argv[2];
const ca = resolveCa(env);
const EXPECTED = [
  'appointments', 'chat_messages', 'dose_logs', 'fcm_tokens', 'health_records', 'medication_reminders',
  'medicines', 'notification_preferences', 'notifications', 'record_images', 'users',
];

const conn = await mysql.createConnection({
  host: env.DB_HOST, port: env.DB_PORT, user: env.DB_USER, password: env.DB_PASSWORD,
  multipleStatements: true, ssl: ca ? { ca, rejectUnauthorized: true } : undefined,
});

try {
  if (cmd === 'migrate') {
    const sql = readFileSync(new URL('../../database/schema.sql', import.meta.url), 'utf8')
      .replace(/CREATE DATABASE[^;]*;/i, '')
      .replace(/USE\s+\w+;/i, '');
    await conn.query(`CREATE DATABASE IF NOT EXISTS \`${env.DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`);
    await conn.query(`USE \`${env.DB_NAME}\``);
    await conn.query(sql);
    console.log(`Schema applied to ${env.DB_NAME} on ${env.DB_HOST}`);
  } else if (cmd !== 'verify') {
    throw new Error('Use: migrate | verify');
  }
  await conn.query(`USE \`${env.DB_NAME}\``);
  const [[v]] = (await conn.query('SELECT VERSION() v')) as unknown as [[{ v: string }]];
  const [[c]] = (await conn.query('SELECT @@character_set_database cs')) as unknown as [[{ cs: string }]];
  const [t] = (await conn.query('SHOW TABLES')) as unknown as [Record<string, string>[]];
  const tables = t.map((r) => Object.values(r)[0]!).sort();
  const [fk] = (await conn.query(
    'SELECT COUNT(*) n FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE CONSTRAINT_SCHEMA = DATABASE()',
  )) as unknown as [{ n: number }[]];
  const missing = EXPECTED.filter((x) => !tables.includes(x));
  console.log(`Server version : ${v.v}`);
  console.log(`Charset        : ${c.cs}`);
  console.log(`TLS verified   : ${ca ? 'yes (CA supplied)' : 'NO - set DB_SSL_CA for Aiven'}`);
  console.log(`Tables (${tables.length}/10)  : ${tables.join(', ')}`);
  console.log(`Foreign keys   : ${fk[0]!.n} (expected 11)`);
  console.log(missing.length || fk[0]!.n !== 11 ? `PROBLEM: missing ${missing.join(', ') || 'none'}` : 'RESULT: OK');
  process.exitCode = missing.length || fk[0]!.n !== 11 ? 1 : 0;
} finally {
  await conn.end();
}
