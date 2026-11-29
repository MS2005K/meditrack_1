// Recreates the throw-away test database from database/schema.sql. Refuses non-test DBs.
import { readFileSync } from 'node:fs';
import mysql from 'mysql2/promise';

const name = process.env.DB_NAME ?? 'meditrack_test';
if (!name.endsWith('_test')) throw new Error('Refusing: DB_NAME must end with _test');

const conn = await mysql.createConnection({
  host: process.env.DB_HOST ?? '127.0.0.1',
  port: Number(process.env.DB_PORT ?? 3306),
  user: process.env.DB_USER ?? 'mt_test',
  password: process.env.DB_PASSWORD ?? 'mt_test_pw',
  multipleStatements: true,
});
const sql = readFileSync(new URL('../../database/schema.sql', import.meta.url), 'utf8')
  .replace(/CREATE DATABASE[^;]*;/i, '')
  .replace(/USE\s+\w+;/i, '');
await conn.query(`DROP DATABASE IF EXISTS \`${name}\`; CREATE DATABASE \`${name}\` CHARACTER SET utf8mb4; USE \`${name}\`;`);
await conn.query(sql);
await conn.end();
console.log(`Test DB ${name} ready`);
