import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';

export interface UserRow {
  id: number;
  firebase_uid: string;
  email: string;
  name: string;
  phone: string | null;
  bio: string | null;
  created_at: Date;
}

export class UserRepository {
  constructor(private readonly db: Db) {}

  async findByUid(uid: string): Promise<UserRow | null> {
    const [rows] = await this.db.execute<RowDataPacket[]>('SELECT * FROM users WHERE firebase_uid = ?', [uid]);
    return (rows[0] as UserRow | undefined) ?? null;
  }

  /** Inserts the profile and its default notification preferences in one transaction. */
  async create(uid: string, email: string, name: string): Promise<UserRow> {
    const conn = await this.db.getConnection();
    try {
      await conn.beginTransaction();
      const [res] = await conn.execute<ResultSetHeader>('INSERT INTO users (firebase_uid, email, name) VALUES (?, ?, ?)', [uid, email, name]);
      await conn.execute('INSERT INTO notification_preferences (user_id) VALUES (?)', [res.insertId]);
      await conn.commit();
    } catch (e) {
      await conn.rollback();
      // A concurrent first sync may have inserted the same uid; fall through to read it.
      if ((e as { code?: string }).code !== 'ER_DUP_ENTRY') throw e;
    } finally {
      conn.release();
    }
    const user = await this.findByUid(uid);
    if (!user) throw new Error('User creation failed');
    return user;
  }

  async update(id: number, name: string, phone: string | null, bio: string | null): Promise<void> {
    await this.db.execute('UPDATE users SET name = ?, phone = ?, bio = ? WHERE id = ?', [name, phone, bio, id]);
  }

  async deleteByUid(uid: string): Promise<void> {
    await this.db.execute('DELETE FROM users WHERE firebase_uid = ?', [uid]);
  }
}
