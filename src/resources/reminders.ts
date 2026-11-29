import { z } from 'zod';
import { notFound } from '../utils/httpError.js';
import { bool, iso, num } from './common.js';
import type { ResourceDef } from './types.js';

const schema = z.object({
  medicine_id: z.number().int().positive(),
  time: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'must be HH:mm'),
  days: z.array(z.number().int().min(1).max(7)).min(1).max(7),
  enabled: z.boolean().default(true),
});

export const reminders: ResourceDef<typeof schema> = {
  path: 'reminders',
  table: 'medication_reminders',
  schema,
  columns: ['medicine_id', 'reminder_time', 'days_of_week', 'enabled'],
  orderBy: 'reminder_time ASC, id ASC',
  toRow: (b) => ({
    medicine_id: b.medicine_id,
    reminder_time: b.time,
    days_of_week: [...new Set(b.days)].sort((a, c) => a - c).join(','),
    enabled: b.enabled ? 1 : 0,
  }),
  fromRow: (r) => ({
    id: num(r.id),
    medicine_id: num(r.medicine_id),
    time: String(r.reminder_time).slice(0, 5),
    days: String(r.days_of_week).split(',').map(Number),
    enabled: bool(r.enabled),
    created_at: iso(r.created_at),
    updated_at: iso(r.updated_at),
  }),
  async beforeSave(db, userId, body) {
    const [rows] = await db.execute('SELECT id FROM medicines WHERE id = ? AND user_id = ?', [body.medicine_id, userId]);
    if ((rows as unknown[]).length === 0) throw notFound('Medicine not found');
  },
};
