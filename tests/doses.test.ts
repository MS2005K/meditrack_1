import request from 'supertest';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { createPool } from '../src/config/db.js';
import { loadEnv } from '../src/config/env.js';
import type { AuthProvider } from '../src/services/authProvider.js';

const fakeAuth: AuthProvider = {
  async verify(t) {
    if (!t.startsWith('tok-')) throw new Error('bad');
    const uid = t.slice(4);
    return { uid, email: `${uid}@test.dev`, emailVerified: true, name: undefined };
  },
  async deleteUser() {},
};
const env = loadEnv({
  NODE_ENV: 'test', DB_HOST: '127.0.0.1',
  DB_USER: process.env.DB_USER ?? 'mt_test', DB_PASSWORD: process.env.DB_PASSWORD ?? 'mt_test_pw',
  DB_NAME: process.env.DB_NAME ?? 'meditrack_test',
} as NodeJS.ProcessEnv);
if (!env.DB_NAME.endsWith('_test')) throw new Error('tests need a _test database');
const db = createPool(env);
const app = createApp(env, db, fakeAuth);
const A = { Authorization: 'Bearer tok-userA' };
const B = { Authorization: 'Bearer tok-userB' };
let medA = 0;

beforeEach(async () => {
  await db.query('DELETE FROM users');
  await request(app).post('/api/auth/sync').set(A).send({});
  await request(app).post('/api/auth/sync').set(B).send({});
  const m = await request(app).post('/api/medicines').set(A).send({ name: 'Panadol', dosage: '500mg', form: 'Tablet', start_date: '2026-11-01' });
  medA = m.body.data.id;
});
afterAll(async () => { await db.end(); });

const mark = (h: Record<string, string>, body: object) => request(app).put('/api/doses').set(h).send(body);
const slot = () => ({ medicine_id: medA, date: '2026-11-29', time: '09:00', status: 'taken' });

describe('dose logs', () => {
  it('requires a token', async () => {
    expect((await request(app).get('/api/doses?from=2026-11-29&to=2026-11-29')).status).toBe(401);
  });

  it('marks a dose and lists it', async () => {
    const r = await mark(A, slot());
    expect(r.status).toBe(200);
    expect(r.body.data).toMatchObject({ medicine_id: medA, date: '2026-11-29', time: '09:00', status: 'taken' });
    const list = await request(app).get('/api/doses?from=2026-11-29&to=2026-11-29').set(A);
    expect(list.body.data).toHaveLength(1);
  });

  it('is idempotent: re-marking the same slot updates it instead of duplicating', async () => {
    await mark(A, slot());
    const again = await mark(A, { ...slot(), status: 'skipped' });
    expect(again.body.data.status).toBe('skipped');
    const list = await request(app).get('/api/doses?from=2026-11-29&to=2026-11-29').set(A);
    expect(list.body.data).toHaveLength(1);
  });

  it('only returns doses inside the requested range', async () => {
    await mark(A, slot());
    await mark(A, { ...slot(), date: '2026-12-05' });
    const list = await request(app).get('/api/doses?from=2026-11-29&to=2026-11-30').set(A);
    expect(list.body.data).toHaveLength(1);
  });

  it('undo removes the log', async () => {
    const id = (await mark(A, slot())).body.data.id;
    expect((await request(app).delete(`/api/doses/${id}`).set(A)).status).toBe(200);
    expect((await request(app).delete(`/api/doses/${id}`).set(A)).status).toBe(404);
  });

  it('user B cannot log against, read or delete user A data', async () => {
    expect((await mark(B, slot())).status).toBe(404);
    const id = (await mark(A, slot())).body.data.id;
    const list = await request(app).get('/api/doses?from=2026-11-29&to=2026-11-29').set(B);
    expect(list.body.data).toEqual([]);
    expect((await request(app).delete(`/api/doses/${id}`).set(B)).status).toBe(404);
  });

  it('rejects bad input', async () => {
    expect((await mark(A, { ...slot(), status: 'maybe' })).status).toBe(400);
    expect((await mark(A, { ...slot(), time: '25:00' })).status).toBe(400);
    expect((await mark(A, { ...slot(), date: '2026-02-30' })).status).toBe(400);
    expect((await request(app).get('/api/doses?from=2026-11-29').set(A)).status).toBe(400);
    expect((await request(app).get('/api/doses?from=2026-01-01&to=2026-12-31').set(A)).status).toBe(400);
  });

  it('deleting the medicine cascades to its dose logs', async () => {
    await mark(A, slot());
    await request(app).delete(`/api/medicines/${medA}`).set(A);
    const list = await request(app).get('/api/doses?from=2026-11-29&to=2026-11-29').set(A);
    expect(list.body.data).toEqual([]);
  });
});
