import { randomUUID } from "node:crypto";
import type { Request, Response } from "express";
import { allow } from "./rateLimit";
import { orders } from "./orderStore";
import { queue } from "../infra/queue";

const newOrderId = () => `o-${randomUUID()}`;

// POST /orders: accept the order now, charge the card later.
export async function create(req: Request, res: Response) {
  const customerId = req.header("X-Customer-Id") ?? "";
  if (!(await allow(customerId))) {
    return res.status(429).set("Retry-After", "60").end();
  }

  const key = req.header("Idempotency-Key") ?? randomUUID();
  const orderId = newOrderId();
  const { bookId, qty } = req.body;

  await orders.insertIfAbsent({ id: orderId, key, customerId, bookId, qty, status: "PENDING" });
  await queue.add("charge-card", { orderId });

  res.status(202).location(`/orders/${orderId}`).json({ orderId });
}
