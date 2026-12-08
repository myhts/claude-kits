import { orders } from "./orderStore";
import { charge } from "./paymentsClient";
import { priceOf } from "./prices";
import { queue } from "../infra/queue";

// One job per order. The queue may deliver a job more than once.
queue.process("charge-card", async (job: { orderId: string }) => {
  const order = await orders.find(job.orderId);
  if (!order || order.status !== "PENDING") return; // this order was handled already

  const amount = priceOf(order.bookId) * order.qty;
  const result = await charge({ idempotencyKey: order.id, customerId: order.customerId, amount });

  await orders.setStatus(order.id, result.ok ? "PAID" : "FAILED");
});
