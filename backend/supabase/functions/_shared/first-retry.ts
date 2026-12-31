// Segunda chance (paso 104): si el primer gancho no sirvió, hasta 2 más sin gastar cupo. Sin base de datos, para testear.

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
