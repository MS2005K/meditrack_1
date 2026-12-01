import type { ResultSetHeader, RowDataPacket } from 'mysql2';
import type { Db } from '../config/db.js';
import type { ResourceDef, Row } from '../resources/types.js';

/** Generic user-scoped CRUD. Every statement filters by user_id; SQL values are always bound. */
export class ResourceRepository {
  constructor(
    private readonly db: Db,
    private readonly def: ResourceDef,
  ) {}

  private get select(): string {
    return this.def.extraSelect ? `SELECT *, ${this.def.extraSelect} FROM` : 'SELECT * FROM';
  }

  async list(userId: number, limit: number, offset: number): Promise<Row[]> {
    // limit/offset are zod-validated integers, so inlining them is safe.
    const [rows] = await this.db.execute<RowDataPacket[]>(
      `${this.select} ${this.def.table} WHERE user_id = ? ORDER BY ${this.def.orderBy} LIMIT ${limit} OFFSET ${offset}`,
      [userId],
    );
    return rows.map((r) => this.def.fromRow(r));
  }

  async get(userId: number, id: number): Promise<Row | null> {
    const [rows] = await this.db.execute<RowDataPacket[]>(
      `${this.select} ${this.def.table} WHERE id = ? AND user_id = ?`,
      [id, userId],
    );
    return rows[0] ? this.def.fromRow(rows[0]) : null;
  }

  async create(userId: number, row: Row): Promise<number> {
    const cols = this.def.columns;
    const [res] = await this.db.execute<ResultSetHeader>(
      `INSERT INTO ${this.def.table} (user_id, ${cols.join(', ')}) VALUES (?, ${cols.map(() => '?').join(', ')})`,
      [userId, ...cols.map((c) => row[c] as never)],
    );
    return res.insertId;
  }

  /** Full replace. Returns false when the row does not exist for this user. */
  async replace(userId: number, id: number, row: Row): Promise<boolean> {
    const cols = this.def.columns;
    await this.db.execute(
      `UPDATE ${this.def.table} SET ${cols.map((c) => `${c} = ?`).join(', ')} WHERE id = ? AND user_id = ?`,
      [...cols.map((c) => row[c] as never), id, userId],
    );
    // affectedRows is 0 for "no change" on MySQL, so existence is checked separately.
    return (await this.get(userId, id)) !== null;
  }

  async remove(userId: number, id: number): Promise<boolean> {
    const [res] = await this.db.execute<ResultSetHeader>(`DELETE FROM ${this.def.table} WHERE id = ? AND user_id = ?`, [id, userId]);
    return res.affectedRows > 0;
  }
}
