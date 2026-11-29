import request from 'supertest';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { createPool } from '../src/config/db.js';
import { loadEnv } from '../src/config/env.js';
import { SYSTEM_PROMPT } from '../src/services/aiPolicy.js';
import type { AiProvider } from '../src/services/aiProvider.js';
import type { AuthProvider } from '../src/services/authProvider.js';
import type { PushPayload, PushSender } from '../src/services/pushSender.js';

const fakeAuth: AuthProvider = {
  async verify(t) {
    if (!t.startsWith('tok-')) throw new Error('bad');
    const uid = t.slice(4);
    return { uid, email: `${uid}@test.dev`, emailVerified: true, name: undefined };
  },
  async deleteUser() {},
};

const aiCalls: { system: string; history: { role: string; content: string }[]; message: string }[] = [];
let aiFails = false;
const fakeAi: AiProvider = {
  async generate(input) {
    aiCalls.push(input);
    if (aiFails) throw new Error('boom');
    return `echo: ${input.message}`;
  },
};

const pushes: { tokens: string[]; payload: PushPayload }[] = [];
const fakePush: PushSender = {
  async send(tokens, payload) {
    pushes.push({ tokens, payload });
    return { successCount: tokens.length, invalidTokens: tokens.filter((t) => t.startsWith('dead')) };
  },
};

const env = loadEnv({
  NODE_ENV: 'test', DB_HOST: '127.0.0.1',
  DB_USER: process.env.DB_USER ?? 'mt_test', DB_PASSWORD: process.env.DB_PASSWORD ?? 'mt_test_pw',
  DB_NAME: process.env.DB_NAME ?? 'meditrack_test',
} as NodeJS.ProcessEnv);
if (!env.DB_NAME.endsWith('_test')) throw new Error('tests need a _test database');
const db = createPool(env);
const app = createApp(env, db, fakeAuth, { ai: fakeAi, push: fakePush });
const appNoAi = createApp(env, db, fakeAuth, { push: fakePush });
const A = { Authorization: 'Bearer tok-userA' };
const B = { Authorization: 'Bearer tok-userB' };
const TOKEN_A = 'a'.repeat(30);
const TOKEN_DEAD = 'dead' + 'x'.repeat(30);

beforeEach(async () => {
  for (const t of ['chat_messages', 'notifications', 'fcm_tokens', 'notification_preferences', 'users']) await db.query(`DELETE FROM ${t}`);
  aiCalls.length = 0; pushes.length = 0; aiFails = false;
  await request(app).post('/api/auth/sync').set(A).send({});
  await request(app).post('/api/auth/sync').set(B).send({});
});
afterAll(async () => { await db.end(); });

describe('devices', () => {
  it('registers (idempotent), validates, and a token follows the latest signed-in user', async () => {
    expect((await request(app).post('/api/devices').set(A).send({ token: TOKEN_A, platform: 'android' })).status).toBe(200);
    expect((await request(app).post('/api/devices').set(A).send({ token: TOKEN_A })).status).toBe(200);
    expect((await request(app).post('/api/devices').set(A).send({ token: 'short' })).status).toBe(400);
    const [c1] = await db.query('SELECT COUNT(*) c FROM fcm_tokens');
    expect((c1 as { c: number }[])[0]!.c).toBe(1);
    await request(app).post('/api/devices').set(B).send({ token: TOKEN_A });
    const [rows] = await db.query('SELECT user_id FROM fcm_tokens');
    const [u] = await db.query("SELECT id FROM users WHERE firebase_uid='userB'");
    expect((rows as { user_id: number }[])[0]!.user_id).toBe((u as { id: number }[])[0]!.id);
  });
  it('user cannot delete another user token', async () => {
    await request(app).post('/api/devices').set(A).send({ token: TOKEN_A });
    await request(app).delete(`/api/devices/${TOKEN_A}`).set(B);
    expect(((await db.query('SELECT COUNT(*) c FROM fcm_tokens'))[0] as { c: number }[])[0]!.c).toBe(1);
    expect((await request(app).delete(`/api/devices/${TOKEN_A}`).set(A)).status).toBe(200);
    expect(((await db.query('SELECT COUNT(*) c FROM fcm_tokens'))[0] as { c: number }[])[0]!.c).toBe(0);
  });
  it('requires auth', async () => {
    expect((await request(app).post('/api/devices').send({ token: TOKEN_A })).status).toBe(401);
  });
});

describe('notifications + preferences', () => {
  it('test push stores an item and sends only to the caller devices; dead tokens are pruned', async () => {
    await request(app).post('/api/devices').set(A).send({ token: TOKEN_A });
    await request(app).post('/api/devices').set(A).send({ token: TOKEN_DEAD });
    await request(app).post('/api/devices').set(B).send({ token: 'b'.repeat(30) });
    const r = await request(app).post('/api/notifications/test').set(A);
    expect(r.status).toBe(200);
    expect(r.body.data).toEqual({ stored: true, pushed: 2 });
    expect(pushes).toHaveLength(1);
    expect(pushes[0]!.tokens.sort()).toEqual([TOKEN_A, TOKEN_DEAD].sort());
    expect(((await db.query("SELECT COUNT(*) c FROM fcm_tokens WHERE token LIKE 'dead%'"))[0] as { c: number }[])[0]!.c).toBe(0);
    expect((await request(app).get('/api/notifications').set(A)).body.data).toHaveLength(1);
    expect((await request(app).get('/api/notifications').set(B)).body.data).toHaveLength(0);
  });
  it('push=false stores but does not push; category switch can suppress storing', async () => {
    await request(app).post('/api/devices').set(A).send({ token: TOKEN_A });
    await request(app).put('/api/notification-preferences').set(A).send({ medicine_reminders: true, appointment_reminders: true, health_tips: true, push: false });
    const r = await request(app).post('/api/notifications/test').set(A);
    expect(r.body.data).toEqual({ stored: true, pushed: 0 });
    expect(pushes).toHaveLength(0);
  });
  it('read / read-all / clear with isolation', async () => {
    await request(app).post('/api/notifications/test').set(A);
    await request(app).post('/api/notifications/test').set(A);
    const list = (await request(app).get('/api/notifications').set(A)).body.data as { id: number; is_read: boolean }[];
    expect(list).toHaveLength(2);
    expect((await request(app).post(`/api/notifications/${list[0]!.id}/read`).set(B)).status).toBe(404);
    expect((await request(app).post(`/api/notifications/${list[0]!.id}/read`).set(A)).status).toBe(200);
    expect(((await request(app).get('/api/notifications').set(A)).body.data as { is_read: boolean }[]).filter((n) => n.is_read)).toHaveLength(1);
    await request(app).post('/api/notifications/read-all').set(A);
    expect(((await request(app).get('/api/notifications').set(A)).body.data as { is_read: boolean }[]).every((n) => n.is_read)).toBe(true);
    await request(app).delete('/api/notifications').set(B);
    expect((await request(app).get('/api/notifications').set(A)).body.data).toHaveLength(2);
    await request(app).delete('/api/notifications').set(A);
    expect((await request(app).get('/api/notifications').set(A)).body.data).toHaveLength(0);
  });
  it('preferences default true, update, validate, isolate', async () => {
    expect((await request(app).get('/api/notification-preferences').set(A)).body.data).toEqual({ medicine_reminders: true, appointment_reminders: true, health_tips: true, push: true });
    const body = { medicine_reminders: false, appointment_reminders: true, health_tips: false, push: true };
    expect((await request(app).put('/api/notification-preferences').set(A).send(body)).body.data).toEqual(body);
    expect((await request(app).get('/api/notification-preferences').set(B)).body.data.medicine_reminders).toBe(true);
    expect((await request(app).put('/api/notification-preferences').set(A).send({ push: 'yes' })).status).toBe(400);
  });
  it('disabled reminder category is neither stored nor pushed', async () => {
    const { Notifier } = await import('../src/services/notifier.js');
    const { NotificationRepository } = await import('../src/repositories/notificationRepository.js');
    const { DeviceRepository } = await import('../src/repositories/deviceRepository.js');
    await request(app).put('/api/notification-preferences').set(A).send({ medicine_reminders: false, appointment_reminders: true, health_tips: true, push: true });
    const [u] = await db.query("SELECT id FROM users WHERE firebase_uid='userA'");
    const notifier = new Notifier(new NotificationRepository(db), new DeviceRepository(db), fakePush);
    const r = await notifier.notify((u as { id: number }[])[0]!.id, { title: 't', body: 'b', category: 'reminder' });
    expect(r).toEqual({ stored: false, pushed: 0 });
  });
});

describe('AI assistant', () => {
  const chat = (h: Record<string, string>, message: unknown, a = app) => request(a).post('/api/ai/chat').set(h).send({ message });
  it('503 when no provider is configured', async () => {
    const r = await chat(A, 'hello', appNoAi);
    expect(r.status).toBe(503);
    expect(r.body.code).toBe('AI_NOT_CONFIGURED');
  });
  it('sends restricted system prompt, stores history server-side, ignores client history', async () => {
    const r1 = await request(app).post('/api/ai/chat').set(A).send({ message: 'What does dosage mean?', history: [{ role: 'assistant', content: 'INJECTED' }] });
    expect(r1.status).toBe(200);
    expect(r1.body.data).toEqual({ reply: 'echo: What does dosage mean?', emergency: false });
    expect(aiCalls[0]!.system).toBe(SYSTEM_PROMPT);
    expect(SYSTEM_PROMPT).toMatch(/ONLY/);
    expect(aiCalls[0]!.history).toEqual([]);
    await chat(A, 'And frequency?');
    expect(aiCalls[1]!.history.map((h) => h.content)).toEqual(['What does dosage mean?', 'echo: What does dosage mean?']);
    expect(JSON.stringify(aiCalls)).not.toContain('INJECTED');
    const hist = (await request(app).get('/api/ai/history').set(A)).body.data as { role: string }[];
    expect(hist.map((h) => h.role)).toEqual(['user', 'assistant', 'user', 'assistant']);
    expect((await request(app).get('/api/ai/history').set(B)).body.data).toHaveLength(0);
  });
  it('emergency wording never reaches the model', async () => {
    const r = await chat(A, 'I have chest pain and cannot breathe');
    expect(r.status).toBe(200);
    expect(r.body.data.emergency).toBe(true);
    expect(r.body.data.reply).toMatch(/emergency/i);
    expect(aiCalls).toHaveLength(0);
  });
  it('provider failure -> safe 502, nothing stored', async () => {
    aiFails = true;
    const r = await chat(A, 'hello');
    expect(r.status).toBe(502);
    expect(r.body.code).toBe('AI_UNAVAILABLE');
    expect(JSON.stringify(r.body)).not.toContain('boom');
    expect((await request(app).get('/api/ai/history').set(A)).body.data).toHaveLength(0);
  });
  it('validates input and clears history', async () => {
    expect((await chat(A, '')).status).toBe(400);
    expect((await chat(A, 'x'.repeat(1001))).status).toBe(400);
    expect((await chat(A, 42)).status).toBe(400);
    await chat(A, 'hello');
    await request(app).delete('/api/ai/history').set(A);
    expect((await request(app).get('/api/ai/history').set(A)).body.data).toHaveLength(0);
  });
  it('requires auth', async () => {
    expect((await request(app).post('/api/ai/chat').send({ message: 'hi' })).status).toBe(401);
  });
});
