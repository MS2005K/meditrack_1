import type { z } from 'zod';
import type { Db } from '../config/db.js';

export type Row = Record<string, unknown>;

/** Describes one user-owned table so a single repository/controller serves all four features. */
export interface ResourceDef<S extends z.ZodTypeAny = z.ZodTypeAny> {
  path: string;
  table: string;
  schema: S;
  /** Writable columns, in order. */
  columns: string[];
  orderBy: string;
  /** Optional computed column(s) appended to SELECT, e.g. `EXISTS(...) AS has_image`. */
  extraSelect?: string;
  toRow(body: z.infer<S>): Row;
  fromRow(row: Row): Row;
  /** Optional ownership/reference checks before insert/update. */
  beforeSave?(db: Db, userId: number, body: z.infer<S>): Promise<void>;
}
