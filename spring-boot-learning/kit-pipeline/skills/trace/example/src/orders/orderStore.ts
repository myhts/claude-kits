import { db } from "../infra/db";

export type Order = {
  id: string;
  key: string;
  customerId: string;
  bookId: string;
  qty: number;
  status: "PENDING" | "PAID" | "FAILED";
};

export const orders = {
  // The duplicate check: a second insert of the same id does nothing.
  async insertIfAbsent(o: Order): Promise<void> {
    await db.query(
      `INSERT INTO orders (id, idempotency_key, customer_id, book_id, qty, status)
       VALUES ($1, $2, $3, $4, $5, $6)
       ON CONFLICT (id) DO NOTHING`,
      [o.id, o.key, o.customerId, o.bookId, o.qty, o.status],
    );
  },

  async find(id: string): Promise<Order | undefined> {
    const { rows } = await db.query("SELECT * FROM orders WHERE id = $1", [id]);
    return rows[0];
  },

  async setStatus(id: string, status: Order["status"]): Promise<void> {
    await db.query("UPDATE orders SET status = $2 WHERE id = $1", [id, status]);
  },
};
