import type { RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';

export class DeviceRepository {
  constructor(private readonly db: Db) {}

  /** A phone token belongs to whoever signed in last on that phone. */
  async upsert(userId: number, token: string, platform: 'android' | 'ios'): Promise<void> {
    await this.db.execute(
      `INSERT INTO fcm_tokens (user_id, token, platform) VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), platform = VALUES(platform)`,
      [userId, token, platform],
    );
  }

  async remove(userId: number, token: string): Promise<void> {
    await this.db.execute('DELETE FROM fcm_tokens WHERE user_id = ? AND token = ?', [userId, token]);
  }

  async removeTokens(tokens: string[]): Promise<void> {
    for (const t of tokens) await this.db.execute('DELETE FROM fcm_tokens WHERE token = ?', [t]);
  }

  async tokensFor(userId: number): Promise<string[]> {
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT token FROM fcm_tokens WHERE user_id = ?', [userId]);
    return rows.map((r) => String(r.token));
  }
}
