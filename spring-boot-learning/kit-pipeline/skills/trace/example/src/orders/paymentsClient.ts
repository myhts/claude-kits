const PARTNER_URL = process.env.PAYMENTS_URL ?? "http://localhost:4010";

export type Charge = { idempotencyKey: string; customerId: string; amount: number };

// The partner charges once for each Idempotency-Key it has not seen before.
export async function charge(c: Charge): Promise<{ ok: boolean }> {
  const res = await fetch(`${PARTNER_URL}/charges`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "Idempotency-Key": c.idempotencyKey },
    body: JSON.stringify({ customer: c.customerId, amount: c.amount }),
    signal: AbortSignal.timeout(2000),
  });
  return { ok: res.ok };
}
