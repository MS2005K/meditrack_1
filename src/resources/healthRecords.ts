import { z } from 'zod';
import { dateStr } from '../utils/validate.js';
import { iso, num, str } from './common.js';
import type { ResourceDef } from './types.js';

const schema = z.object({
  title: z.string().trim().min(1).max(150),
  record_type: z.enum(['Lab report', 'Prescription', 'Vaccination', 'Doctor note', 'Other']),
  record_date: dateStr,
  provider: z.string().trim().max(150).nullish(),
  notes: z.string().trim().max(2000).nullish(),
});

export const healthRecords: ResourceDef<typeof schema> = {
  path: 'health-records',
  table: 'health_records',
  schema,
  columns: ['title', 'record_type', 'record_date', 'provider', 'notes'],
  orderBy: 'record_date DESC, id DESC',
  extraSelect: 'EXISTS(SELECT 1 FROM record_images ri WHERE ri.record_id = health_records.id) AS has_image',
  toRow: (b) => ({ ...b, provider: b.provider ?? null, notes: b.notes ?? null }),
  fromRow: (r) => ({
    id: num(r.id),
    title: r.title,
    record_type: r.record_type,
    record_date: str(r.record_date),
    provider: str(r.provider),
    notes: str(r.notes),
    has_image: Number(r.has_image) === 1,
    created_at: iso(r.created_at),
    updated_at: iso(r.updated_at),
  }),
};
