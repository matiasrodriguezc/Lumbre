// Segunda chance del primer gancho (paso 104).

import { assertEquals } from "jsr:@std/assert@1";
import { offeredRetries, retriesLeft } from "../_shared/first-retry.ts";

Deno.test("sin ganchos no hay segunda chance", () => {
  assertEquals(retriesLeft([]), 0);
});

Deno.test("el primer gancho descartado deja 2 más", () => {
  assertEquals(retriesLeft(["discarded"]), 2);
});

Deno.test("el reintento descartado deja 1 más", () => {
  assertEquals(retriesLeft(["discarded", "discarded"]), 1);
});

Deno.test("después del segundo reintento no hay más", () => {
  assertEquals(retriesLeft(["discarded", "discarded", "discarded"]), 0);
});

Deno.test("si un gancho sirvió o sigue por hacer, no hay segunda chance", () => {
  assertEquals(retriesLeft(["saved"]), 0);
  assertEquals(retriesLeft(["pending"]), 0);
  assertEquals(retriesLeft(["discarded", "revealed"]), 0);
});

Deno.test("Hoy ofrece la segunda chance desde el primer gancho, aunque siga por hacer", () => {
  assertEquals(offeredRetries(["pending"]), 2);
  assertEquals(offeredRetries(["revealed"]), 2);
  assertEquals(offeredRetries(["discarded"]), 2);
  assertEquals(offeredRetries(["pending", "discarded"]), 1);
});

Deno.test("Hoy no ofrece la segunda chance si un gancho sirvió o ya van tres", () => {
  assertEquals(offeredRetries([]), 0);
  assertEquals(offeredRetries(["saved"]), 0);
  assertEquals(offeredRetries(["pending", "saved"]), 0);
  assertEquals(offeredRetries(["pending", "discarded", "discarded"]), 0);
});
