import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';

export interface StoredImage {
  mimeType: string;
  data: Buffer;
}

/** One optional photo per health record. Every statement is scoped by user_id. */
export class RecordImageRepository {
  constructor(private readonly db: Db) {}

  async recordExists(userId: number, recordId: number): Promise<boolean> {
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT 1 FROM health_records WHERE id = ? AND user_id = ?', [recordId, userId]);
    return rows.length > 0;
  }

  async save(userId: number, recordId: number, image: StoredImage): Promise<void> {
    await this.db.execute(
      `INSERT INTO record_images (record_id, user_id, mime_type, data) VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE mime_type = VALUES(mime_type), data = VALUES(data)`,
      [recordId, userId, image.mimeType, image.data],
    );
  }

  async get(userId: number, recordId: number): Promise<StoredImage | null> {
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT mime_type, data FROM record_images WHERE record_id = ? AND user_id = ?', [recordId, userId]);
    const r = rows[0];
    return r ? { mimeType: String(r.mime_type), data: r.data as Buffer } : null;
  }

  async remove(userId: number, recordId: number): Promise<boolean> {
    const [res] = await this.db.execute<ResultSetHeader>('DELETE FROM record_images WHERE record_id = ? AND user_id = ?', [recordId, userId]);
    return res.affectedRows > 0;
  }
}
