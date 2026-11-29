import mysql, { type Pool } from 'mysql2/promise';
import type { Env } from './env.js';
import { resolveCa } from './ssl.js';

export type Db = Pool;

/** Creates the shared pool. Aiven requires TLS: pass DB_SSL_CA to verify the server certificate. */
export function createPool(env: Env): Db {
  const ca = resolveCa(env);
  return mysql.createPool({
    host: env.DB_HOST,
    port: env.DB_PORT,
    user: env.DB_USER,
    password: env.DB_PASSWORD,
    database: env.DB_NAME,
    waitForConnections: true,
    connectionLimit: env.DB_POOL_SIZE,
    timezone: 'Z',
    dateStrings: ['DATE'],
    charset: 'utf8mb4',
    ssl: ca ? { ca, rejectUnauthorized: true } : undefined,
  });
}
