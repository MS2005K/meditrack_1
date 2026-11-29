import { readFileSync } from 'node:fs';
import type { Env } from './env.js';

type CaEnv = Pick<Env, 'DB_SSL_CA' | 'DB_SSL_CA_FILE' | 'DB_SSL_CA_BASE64'>;

/**
 * CA certificate text, first match wins:
 * DB_SSL_CA_BASE64 (base64 of ca.pem; best for Vercel), DB_SSL_CA_FILE (path), DB_SSL_CA (text with \n).
 * Empty string = no TLS.
 */
export function resolveCa(env: CaEnv): string {
  if (env.DB_SSL_CA_BASE64) return Buffer.from(env.DB_SSL_CA_BASE64.trim(), 'base64').toString('utf8');
  if (env.DB_SSL_CA_FILE) return readFileSync(env.DB_SSL_CA_FILE, 'utf8');
  return env.DB_SSL_CA.replace(/\\n/g, '\n');
}
