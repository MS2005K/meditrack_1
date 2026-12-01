import request from 'supertest';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { createPool } from '../src/config/db.js';
import { loadEnv } from '../src/config/env.js';
import type { AuthProvider } from '../src/services/authProvider.js';

const deleted: string[] = [];
// Fake provider: token "tok-<uid>" => uid. No Firebase involved.
const fake: AuthProvider = {
  async verify(t) {
    if (!t.startsWith('tok-')) throw new Error('bad');
    const uid = t.slice(4);
    return { uid, email: `${uid}@test.dev`, emailVerified: true, name: undefined };
  },
  async deleteUser(uid) {
    deleted.push(uid);
  },
};

const env = loadEnv({
  NODE_ENV: 'test', DB_HOST: '127.0.0.1', DB_USER: process.env.DB_USER ?? 'mt_test', DB_PASSWORD: process.env.DB_PASSWORD ?? 'mt_test_pw', DB_NAME: process.env.DB_NAME ?? 'meditrack_test',
} as NodeJS.ProcessEnv);
if (!env.DB_NAME.endsWith('_test')) throw new Error('tests need a _test database');
const db = createPool(env);
const app = createApp(env, db, fake);
const A = { Authorization: 'Bearer tok-userA' };
const B = { Authorization: 'Bearer tok-userB' };
const med = { name: 'Paracetamol', dosage: '500mg', form: 'Tablet', start_date: '2026-01-01' };

beforeEach(async () => {
  for (const t of ['medication_reminders', 'medicines', 'appointments', 'record_images', 'health_records', 'notification_preferences', 'users']) {
    await db.query(`DELETE FROM ${t}`);
  }
  deleted.length = 0;
});
afterAll(async () => { await db.end(); });

const sync = (h: Record<string, string>, name?: string) => request(app).post('/api/auth/sync').set(h).send(name ? { name } : {});

describe('system', () => {
  it('health and ready', async () => {
    expect((await request(app).get('/health')).body.data.status).toBe('up');
    expect((await request(app).get('/ready')).status).toBe(200);
  });
  it('unknown route 404 envelope', async () => {
    const r = await request(app).get('/nope');
    expect(r.status).toBe(404);
    expect(r.body.success).toBe(false);
  });
});

describe('auth', () => {
  it('rejects missing and invalid tokens', async () => {
    expect((await request(app).get('/api/medicines')).status).toBe(401);
    const r = await request(app).get('/api/medicines').set('Authorization', 'Bearer garbage');
    expect(r.status).toBe(401);
    expect(r.body.code).toBe('INVALID_TOKEN');
  });
  it('403 before sync, then sync is idempotent', async () => {
    const r = await request(app).get('/api/medicines').set(A);
    expect(r.status).toBe(403);
    expect(r.body.code).toBe('PROFILE_NOT_SYNCED');
    const s1 = await sync(A, 'Ali');
    expect(s1.status).toBe(201);
    const s2 = await sync(A);
    expect(s2.status).toBe(200);
    expect(s2.body.data.id).toBe(s1.body.data.id);
    const [prefs] = await db.query('SELECT COUNT(*) c FROM notification_preferences');
    expect((prefs as { c: number }[])[0]!.c).toBe(1);
  });
  it('ignores client-supplied user ids', async () => {
    await sync(A); await sync(B);
    await request(app).post('/api/medicines').set(A).send({ ...med, user_id: 999 });
    expect((await request(app).get('/api/medicines').set(B)).body.data).toHaveLength(0);
    expect((await request(app).get('/api/medicines').set(A)).body.data).toHaveLength(1);
  });
});

describe('profile', () => {
  it('get, update, validation, delete', async () => {
    await sync(A, 'Ali');
    expect((await request(app).get('/api/users/me').set(A)).body.data.name).toBe('Ali');
    const u = await request(app).put('/api/users/me').set(A).send({ name: 'Ali K', phone: '+92 300 1234567', bio: 'hi' });
    expect(u.status).toBe(200);
    expect(u.body.data.phone).toBe('+92 300 1234567');
    expect((await request(app).put('/api/users/me').set(A).send({ name: '' })).status).toBe(400);
    expect((await request(app).delete('/api/users/me').set(A)).status).toBe(200);
    expect(deleted).toEqual(['userA']);
    expect((await request(app).delete('/api/users/me').set(A)).status).toBe(200);
  });
  it('delete cascades the user data', async () => {
    await sync(A);
    await request(app).post('/api/medicines').set(A).send(med);
    await request(app).delete('/api/users/me').set(A);
    const [r] = await db.query('SELECT COUNT(*) c FROM medicines');
    expect((r as { c: number }[])[0]!.c).toBe(0);
  });
});

describe('medicines CRUD + isolation', () => {
  it('full lifecycle', async () => {
    await sync(A);
    const c = await request(app).post('/api/medicines').set(A).send(med);
    expect(c.status).toBe(201);
    const id = c.body.data.id;
    expect(c.body.data.start_date).toBe('2026-01-01');
    expect((await request(app).get(`/api/medicines/${id}`).set(A)).body.data.name).toBe('Paracetamol');
    const p = await request(app).put(`/api/medicines/${id}`).set(A).send({ ...med, dosage: '1000mg' });
    expect(p.body.data.dosage).toBe('1000mg');
    const same = await request(app).put(`/api/medicines/${id}`).set(A).send({ ...med, dosage: '1000mg' });
    expect(same.status).toBe(200);
    expect((await request(app).delete(`/api/medicines/${id}`).set(A)).status).toBe(200);
    expect((await request(app).get(`/api/medicines/${id}`).set(A)).status).toBe(404);
  });
  it('user B cannot read, update or delete user A rows', async () => {
    await sync(A); await sync(B);
    const id = (await request(app).post('/api/medicines').set(A).send(med)).body.data.id;
    expect((await request(app).get(`/api/medicines/${id}`).set(B)).status).toBe(404);
    expect((await request(app).put(`/api/medicines/${id}`).set(B).send(med)).status).toBe(404);
    expect((await request(app).delete(`/api/medicines/${id}`).set(B)).status).toBe(404);
    expect((await request(app).get(`/api/medicines/${id}`).set(A)).status).toBe(200);
  });
  it('validation errors', async () => {
    await sync(A);
    const bad = [
      { ...med, name: '' }, { ...med, form: 'Pill' }, { ...med, start_date: '01/01/2026' },
      { ...med, end_date: '2025-01-01' },
    ];
    for (const b of bad) expect((await request(app).post('/api/medicines').set(A).send(b)).status).toBe(400);
    expect((await request(app).get('/api/medicines/abc').set(A)).status).toBe(400);
    expect((await request(app).get('/api/medicines?limit=9999').set(A)).status).toBe(400);
  });
  it('SQL injection text is stored literally', async () => {
    await sync(A);
    const evil = "x'); DROP TABLE medicines;--";
    const r = await request(app).post('/api/medicines').set(A).send({ ...med, name: evil });
    expect(r.status).toBe(201);
    expect(r.body.data.name).toBe(evil);
  });
  it('pagination', async () => {
    await sync(A);
    for (const n of ['a', 'b', 'c']) await request(app).post('/api/medicines').set(A).send({ ...med, name: n });
    const r = await request(app).get('/api/medicines?limit=2&offset=1').set(A);
    expect(r.body.data.map((m: { name: string }) => m.name)).toEqual(['b', 'c']);
  });
});

describe('reminders', () => {
  it('maps time/days and blocks foreign medicines', async () => {
    await sync(A); await sync(B);
    const mid = (await request(app).post('/api/medicines').set(A).send(med)).body.data.id;
    const body = { medicine_id: mid, time: '08:30', days: [5, 1, 3, 3], enabled: true };
    const c = await request(app).post('/api/reminders').set(A).send(body);
    expect(c.status).toBe(201);
    expect(c.body.data.time).toBe('08:30');
    expect(c.body.data.days).toEqual([1, 3, 5]);
    expect((await request(app).post('/api/reminders').set(B).send(body)).status).toBe(404);
    expect((await request(app).post('/api/reminders').set(A).send({ ...body, time: '25:00' })).status).toBe(400);
    expect((await request(app).post('/api/reminders').set(A).send({ ...body, days: [8] })).status).toBe(400);
    await request(app).delete(`/api/medicines/${mid}`).set(A);
    expect((await request(app).get('/api/reminders').set(A)).body.data).toHaveLength(0);
  });
});

describe('appointments and health records', () => {
  it('appointment stores UTC and round-trips', async () => {
    await sync(A);
    const at = '2026-12-01T09:30:00.000Z';
    const c = await request(app).post('/api/appointments').set(A).send({ doctor_name: 'Dr X', scheduled_at: at, location: 'City Clinic' });
    expect(c.status).toBe(201);
    expect(c.body.data.scheduled_at).toBe(at);
    expect(c.body.data.status).toBe('upcoming');
    expect((await request(app).post('/api/appointments').set(A).send({ doctor_name: 'Dr X', scheduled_at: 'tomorrow', location: 'City Clinic' })).status).toBe(400);
    expect((await request(app).post('/api/appointments').set(A).send({ doctor_name: 'Dr X', scheduled_at: at })).status).toBe(400);
    expect((await request(app).post('/api/appointments').set(A).send({ doctor_name: 'Dr X', scheduled_at: at, location: '  ' })).status).toBe(400);
  });
  it('health record CRUD and isolation', async () => {
    await sync(A); await sync(B);
    const rec = { title: 'CBC', record_type: 'Lab report', record_date: '2026-02-02' };
    const id = (await request(app).post('/api/health-records').set(A).send(rec)).body.data.id;
    expect((await request(app).get('/api/health-records').set(B)).body.data).toHaveLength(0);
    expect((await request(app).delete(`/api/health-records/${id}`).set(B)).status).toBe(404);
    expect((await request(app).post('/api/health-records').set(A).send({ ...rec, record_type: 'X' })).status).toBe(400);
  });
});

describe('record photos', () => {
  const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(32, 1)]);
  const rec = { title: 'X-ray', record_type: 'Lab report', record_date: '2026-02-02' };
  const mk = async () => (await request(app).post('/api/health-records').set(A).send(rec)).body.data.id as number;
  it('upload, flag, fetch, isolation, delete', async () => {
    await sync(A); await sync(B);
    const id = await mk();
    expect((await request(app).get(`/api/health-records/${id}`).set(A)).body.data.has_image).toBe(false);
    const put = await request(app).put(`/api/health-records/${id}/image`).set(A).set('Content-Type', 'image/png').send(png);
    expect(put.status).toBe(200);
    expect((await request(app).get(`/api/health-records/${id}`).set(A)).body.data.has_image).toBe(true);
    const got = await request(app).get(`/api/health-records/${id}/image`).set(A).buffer(true).parse((r, cb) => {
      const c: Buffer[] = []; r.on('data', (d: Buffer) => c.push(d)); r.on('end', () => cb(null, Buffer.concat(c)));
    });
    expect(got.status).toBe(200);
    expect(got.headers['content-type']).toBe('image/png');
    expect((got.body as Buffer).equals(png)).toBe(true);
    expect((await request(app).get(`/api/health-records/${id}/image`).set(B)).status).toBe(404);
    expect((await request(app).put(`/api/health-records/${id}/image`).set(B).set('Content-Type', 'image/png').send(png)).status).toBe(404);
    expect((await request(app).delete(`/api/health-records/${id}/image`).set(A)).status).toBe(200);
    expect((await request(app).get(`/api/health-records/${id}/image`).set(A)).status).toBe(404);
  });
  it('rejects fake, empty, wrong-type and oversized files', async () => {
    await sync(A);
    const id = await mk();
    const put = (type: string, body: Buffer) => request(app).put(`/api/health-records/${id}/image`).set(A).set('Content-Type', type).send(body);
    expect((await put('image/png', Buffer.from('not an image at all'))).status).toBe(400);
    expect((await put('image/jpeg', png)).status).toBe(400);
    expect((await put('image/png', Buffer.alloc(0))).status).toBe(400);
    expect((await put('image/png', Buffer.concat([png, Buffer.alloc(3 * 1024 * 1024)]))).status).toBe(413);
  });
});
