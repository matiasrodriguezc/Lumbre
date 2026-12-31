// Segunda chance (paso 104): si el primer gancho no sirvió, hasta 2 más sin gastar el cupo de ganchos extra.
// Sin base de datos, para testear. Desde la auditoría del 31/12 (L2) el reintento pasa por consume_credit() con el cupo
// `first_retry` (2 en total) y lo decide claim_first_retry() en la base, con la misma regla que retryClaimAllowed().

export const FIRST_SPARK_RETRIES = 2;

/**
 * `statuses`: los estados de los ganchos de la persona (alcanza con los primeros 4). Vale mientras todos estén
 * descartados y sean 1 o 2: con el primero descartado quedan 2, con el reintento descartado queda 1.
 */
export function retriesLeft(statuses: string[]): number {
  if (statuses.length === 0 || statuses.length > FIRST_SPARK_RETRIES) return 0;
  if (!statuses.every((s) => s === "discarded")) return 0;
  return FIRST_SPARK_RETRIES + 1 - statuses.length;
}

/**
 * Lo que ofrece Hoy: cuántos ganchos sin cupo habría si el gancho más nuevo no sirve. `statuses` va del más nuevo
 * al más viejo. Vale con 1 o 2 ganchos, los anteriores descartados y el más nuevo sin guardar. La app lo ofrece
 * recién cuando el más nuevo queda descartado; ahí `retriesLeft` da lo mismo.
 */
export function offeredRetries(statuses: string[]): number {
  if (statuses.length === 0 || statuses.length > FIRST_SPARK_RETRIES) return 0;
  const [newest, ...older] = statuses;
  if (newest === "saved" || !older.every((s) => s === "discarded")) return 0;
  return FIRST_SPARK_RETRIES + 1 - statuses.length;
}

/**
 * La regla de claim_first_retry() (migración 20261231120000): con n ganchos, todos descartados, ya se usaron n − 1
 * reintentos. Si el cupo `first_retry` usado llega a n, otro pedido ya tomó este reintento y todavía no creó su gancho:
 * así dos pedidos simultáneos no pasan los dos.
 */
export function retryClaimAllowed(statuses: string[], used: number): boolean {
  return retriesLeft(statuses) > 0 && used < statuses.length;
}
