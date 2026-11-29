import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';
import type { ChatTurn } from '../services/aiProvider.js';

export class ChatRepository {
  constructor(private readonly db: Db) {}

  async add(userId: number, role: 'user' | 'assistant', content: string): Promise<void> {
    await this.db.execute('INSERT INTO chat_messages (user_id, role, content) VALUES (?, ?, ?)', [userId, role, content]);
  }

  /** Oldest-first, last [limit] messages of this user only. */
  async recent(userId: number, limit: number): Promise<(ChatTurn & { created_at: Date })[]> {
    const [rows] = await this.db.execute<RowDataPacket[]>(
      `SELECT role, content, created_at FROM (
         SELECT id, role, content, created_at FROM chat_messages WHERE user_id = ? ORDER BY id DESC LIMIT ${limit}
       ) t ORDER BY id ASC`,
      [userId],
    );
    return rows as (ChatTurn & { created_at: Date })[];
  }

  async clear(userId: number): Promise<void> {
    await this.db.execute<ResultSetHeader>('DELETE FROM chat_messages WHERE user_id = ?', [userId]);
  }
}
