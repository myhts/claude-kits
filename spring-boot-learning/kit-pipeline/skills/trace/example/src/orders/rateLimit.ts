import { redis } from "../infra/redis";

const LIMIT = 20; // orders per customer per minute
const WINDOW_SECONDS = 60;

// One counter per customer and minute. Over the limit, the caller answers 429.
export async function allow(customerId: string): Promise<boolean> {
  const bucket = `orders:${customerId}:${Math.floor(Date.now() / 1000 / WINDOW_SECONDS)}`;
  const used = await redis.incr(bucket);
  if (used === 1) await redis.expire(bucket, WINDOW_SECONDS);
  return used <= LIMIT;
}
