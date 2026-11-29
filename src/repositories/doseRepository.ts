import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';
import { iso, num } from '../resources/common.js';

export type DoseStatus = 'taken' | 'skipped';

export interface DoseInput {
  medicineId: number;
  date: string; // YYYY-MM-DD (the user's local day)
  time: string; // HH:mm
  status: DoseStatus;
}

const toJson = (r: RowDataPacket) => ({
  id: num(r.id),
  medicine_id: num(r.medicine_id),
  date: String(r.dose_date),
  time: String(r.dose_time).slice(0, 5),
  status: r.status as DoseStatus,
  logged_at: iso(r.logged_at),
});

/** Taken/skipped history. Every statement filters by user_id; values are always bound. */
export class DoseRepository {
  constructor(private readonly db: Db) {}

  async list(userId: number, from: string, to: string) {
    const [rows] = await this.db.execute<RowDataPacket[]>(
      'SELECT * FROM dose_logs WHERE user_id = ? AND dose_date BETWEEN ? AND ? ORDER BY dose_date, dose_time, id',
      [userId, from, to],
    );
    return rows.map(toJson);
  }

  async medicineExists(userId: number, medicineId: number): Promise<boolean> {
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT id FROM medicines WHERE id = ? AND user_id = ?', [medicineId, userId]);
    return rows.length > 0;
  }

  /** Marks (or re-marks) one dose slot; the unique key makes this idempotent. */
  async upsert(userId: number, d: DoseInput) {
    await this.db.execute(
      `INSERT INTO dose_logs (user_id, medicine_id, dose_date, dose_time, status) VALUES (?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE status = VALUES(status)`,
      [userId, d.medicineId, d.date, `${d.time}:00`, d.status],
    );
    const [rows] = await this.db.execute<RowDataPacket[]>(
      'SELECT * FROM dose_logs WHERE user_id = ? AND medicine_id = ? AND dose_date = ? AND dose_time = ?',
      [userId, d.medicineId, d.date, `${d.time}:00`],
    );
    return toJson(rows[0]!);
  }

  async remove(userId: number, id: number): Promise<boolean> {
    const [res] = await this.db.execute<ResultSetHeader>('DELETE FROM dose_logs WHERE id = ? AND user_id = ?', [id, userId]);
    return res.affectedRows > 0;
  }
}
