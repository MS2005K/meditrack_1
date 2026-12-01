import { z } from 'zod';
import { iso, num, str } from './common.js';
import type { ResourceDef } from './types.js';

const schema = z.object({
  doctor_name: z.string().trim().min(1).max(100),
  specialty: z.string().trim().max(100).nullish(),
  location: z.string().trim().min(1, 'Location is required').max(150),
  scheduled_at: z.string().datetime({ message: 'must be an ISO-8601 UTC timestamp' }),
  notes: z.string().trim().max(500).nullish(),
  status: z.enum(['upcoming', 'completed', 'cancelled']).default('upcoming'),
});

const toMysql = (isoStr: string) => new Date(isoStr).toISOString().slice(0, 19).replace('T', ' ');

export const appointments: ResourceDef<typeof schema> = {
  path: 'appointments',
  table: 'appointments',
  schema,
  columns: ['doctor_name', 'specialty', 'location', 'scheduled_at', 'notes', 'status'],
  orderBy: 'scheduled_at ASC, id ASC',
  toRow: (b) => ({
    doctor_name: b.doctor_name,
    specialty: b.specialty ?? null,
    location: b.location,
    scheduled_at: toMysql(b.scheduled_at),
    notes: b.notes ?? null,
    status: b.status,
  }),
  fromRow: (r) => ({
    id: num(r.id),
    doctor_name: r.doctor_name,
    specialty: str(r.specialty),
    location: str(r.location),
    scheduled_at: iso(r.scheduled_at),
    notes: str(r.notes),
    status: r.status,
    created_at: iso(r.created_at),
    updated_at: iso(r.updated_at),
  }),
};
