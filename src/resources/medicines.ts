import { z } from 'zod';
import { dateStr } from '../utils/validate.js';
import { iso, num, str } from './common.js';
import type { ResourceDef } from './types.js';

const schema = z
  .object({
    name: z.string().trim().min(1).max(100),
    dosage: z.string().trim().min(1).max(50),
    form: z.enum(['Tablet', 'Capsule', 'Syrup', 'Injection', 'Drops', 'Other']),
    instructions: z.string().trim().max(255).nullish(),
    start_date: dateStr,
    end_date: dateStr.nullish(),
    notes: z.string().trim().max(500).nullish(),
  })
  .refine((b) => !b.end_date || b.end_date >= b.start_date, {
    message: 'end_date must not be before start_date',
    path: ['end_date'],
  });

export const medicines: ResourceDef<typeof schema> = {
  path: 'medicines',
  table: 'medicines',
  schema,
  columns: ['name', 'dosage', 'form', 'instructions', 'start_date', 'end_date', 'notes'],
  orderBy: 'name ASC, id ASC',
  toRow: (b) => ({ ...b, instructions: b.instructions ?? null, end_date: b.end_date ?? null, notes: b.notes ?? null }),
  fromRow: (r) => ({
    id: num(r.id),
    name: r.name,
    dosage: r.dosage,
    form: r.form,
    instructions: str(r.instructions),
    start_date: str(r.start_date),
    end_date: str(r.end_date),
    notes: str(r.notes),
    created_at: iso(r.created_at),
    updated_at: iso(r.updated_at),
  }),
};
