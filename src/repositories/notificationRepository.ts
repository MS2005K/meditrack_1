import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';
import { bool, iso, num } from '../resources/common.js';

export type Category = 'reminder' | 'appointment' | 'tip' | 'system';

export interface PrefsRow {
  medicine_reminders: boolean;
  appointment_reminders: boolean;
  health_tips: boolean;
  push: boolean;
}

const toJson = (r: RowDataPacket) => ({
  id: num(r.id),
  title: r.title as string,
  body: r.body as string,
  category: r.category as string,
  is_read: bool(r.is_read),
  created_at: iso(r.created_at),
});

export class NotificationRepository {
  constructor(private readonly db: Db) {}

  async list(userId: number, limit: number, offset: number) {
    const [rows] = await this.db.execute<RowDataPacket[]>(
      `SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT ${limit} OFFSET ${offset}`,
      [userId],
    );
    return rows.map(toJson);
  }

  async add(userId: number, title: string, body: string, category: Category) {
    const [res] = await this.db.execute<ResultSetHeader>(
      'INSERT INTO notifications (user_id, title, body, category) VALUES (?, ?, ?, ?)',
      [userId, title, body, category],
    );
    return res.insertId;
  }

  /** Saves an on-device alarm to the history once per day (same text = same alert). */
  async addOncePerDay(userId: number, title: string, body: string, category: Category) {
    const [rows] = await this.db.execute<RowDataPacket[]>(
      'SELECT id FROM notifications WHERE user_id = ? AND title = ? AND body = ? AND DATE(created_at) = CURDATE() LIMIT 1',
      [userId, title, body],
    );
    if (rows.length > 0) return { id: num(rows[0]!.id), created: false };
    return { id: await this.add(userId, title, body, category), created: true };
  }

  async markRead(userId: number, id: number): Promise<boolean> {
    await this.db.execute('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?', [id, userId]);
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT id FROM notifications WHERE id = ? AND user_id = ?', [id, userId]);
    return rows.length > 0;
  }

  async markAllRead(userId: number): Promise<void> {
    await this.db.execute('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [userId]);
  }

  async clearAll(userId: number): Promise<void> {
    await this.db.execute('DELETE FROM notifications WHERE user_id = ?', [userId]);
  }

  async prefs(userId: number): Promise<PrefsRow> {
    await this.db.execute('INSERT IGNORE INTO notification_preferences (user_id) VALUES (?)', [userId]);
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT * FROM notification_preferences WHERE user_id = ?', [userId]);
    const r = rows[0]!;
    return {
      medicine_reminders: bool(r.medicine_reminders),
      appointment_reminders: bool(r.appointment_reminders),
      health_tips: bool(r.health_tips),
      push: bool(r.push),
    };
  }

  async savePrefs(userId: number, p: PrefsRow): Promise<void> {
    await this.db.execute(
      `UPDATE notification_preferences SET medicine_reminders = ?, appointment_reminders = ?, health_tips = ?, push = ? WHERE user_id = ?`,
      [p.medicine_reminders ? 1 : 0, p.appointment_reminders ? 1 : 0, p.health_tips ? 1 : 0, p.push ? 1 : 0, userId],
    );
  }
}
