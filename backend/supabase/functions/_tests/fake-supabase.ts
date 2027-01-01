// Una base de Supabase falsa para probar los handlers de las Edge Functions sin Docker (auditoría O6).
//
// Atiende por `fetch` lo mismo que el stack real: Auth (/auth/v1/user), PostgREST (/rest/v1/<tabla> con los filtros
// que usan las funciones) y las RPC (/rest/v1/rpc/<función>), más PostHog (los eventos quedan en `events`) y APNs
// (las push quedan en `apns`).
// Las tablas son listas en memoria y cada RPC es una función de JS que imita a la de la migración. El select no
// proyecta columnas: devuelve la fila entera, más los embeds de sparks (concept_a, concept_b, project, aimed).
//
// Uso: `const db = new FakeSupabase(); await loadHandler("today", db)` y después `db.call(handler, token, body)`.
// El handler se captura reemplazando Deno.serve antes de importar el index.ts de la función.

import { retryClaimAllowed } from "../_shared/first-retry.ts";

// deno-lint-ignore no-explicit-any
export type Row = Record<string, any>;
export type RpcContext = { userId: string | null; db: FakeSupabase };
export type Rpc = (args: Row, ctx: RpcContext) => unknown | Promise<unknown>;

/** Error de la base: el mensaje viaja como en PostgREST (los códigos del contrato pasan como ApiError). */
export class DbRaise extends Error {
  constructor(message: string, public code = "P0001") {
    super(message);
  }
}

export const TODAY = "2026-12-31";

// Las variables que las funciones leen al importar. Se fijan antes de cualquier import dinámico.
Deno.env.set("SUPABASE_URL", "http://fake.supabase");
Deno.env.set("SUPABASE_ANON_KEY", "anon-key");
Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-key");
Deno.env.set("LUMBRE_AI_PROVIDER", "local");
Deno.env.set("LUMBRE_EMBEDDINGS", "local");
Deno.env.set("POSTHOG_API_KEY", "phc_test");
Deno.env.set("POSTHOG_HOST", "http://fake.posthog");

let current: FakeSupabase | null = null;
const realFetch = globalThis.fetch;

globalThis.fetch = ((input: string | URL | Request, init?: RequestInit) => {
  const request = input instanceof Request ? input : new Request(input.toString(), init);
  if (!current) return realFetch(request);
  return current.handle(request);
}) as typeof fetch;

export class FakeSupabase {
  tables = new Map<string, Row[]>();
  rpcs = new Map<string, Rpc>();
  /** token → usuario de Auth. */
  sessions = new Map<string, { id: string; is_anonymous: boolean }>();
  /** Cupos usados: `${user}|${kind}|${period}` → usados. */
  ledger = new Map<string, number>();
  /** Eventos que llegaron a PostHog. */
  events: Array<{ event: string; distinct_id: string; properties: Row }> = [];
  /** Push que llegaron a APNs: el token del dispositivo y el cuerpo. */
  apns: Array<{ device: string; body: Row }> = [];
  /** Cada RPC llamada, en orden. */
  rpcCalls: Array<{ fn: string; args: Row }> = [];
  /** Con true, el modelo falla en cada llamada (como un tope de gasto alcanzado: no se reintenta). */
  aiDown = false;
  /** Pausa artificial dentro de las RPC, para que dos pedidos simultáneos se intercalen. */
  rpcDelayMs = 0;
  private seq = 0;

  constructor() {
    current = this;
    installStandardRpcs(this);
    this.insert("app_config", [{ key: "project_aim_enabled", value: true }]);
    this.insert("plan_limits", PLAN_LIMITS.map((l) => ({ earned_every: null, ...l })));
  }

  table(name: string): Row[] {
    if (!this.tables.has(name)) this.tables.set(name, []);
    return this.tables.get(name)!;
  }

  insert(name: string, rows: Row[]): Row[] {
    const out = rows.map((r) => ({ id: r.id ?? this.uuid(), created_at: r.created_at ?? this.now(), ...r }));
    this.table(name).push(...out);
    return out;
  }

  uuid(): string {
    this.seq++;
    return `00000000-0000-4000-8000-${this.seq.toString(16).padStart(12, "0")}`;
  }

  /** Marcas de tiempo crecientes: el orden por created_at es el orden de creación. */
  now(): string {
    return new Date(Date.UTC(2026, 11, 31, 12, 0, 0) + this.seq++ * 1000).toISOString();
  }

  used(userId: string, kind: string): number {
    let total = 0;
    for (const [key, value] of this.ledger) if (key.startsWith(`${userId}|${kind}|`)) total += value;
    return total;
  }

  /** Crea un usuario con perfil, consentimiento y conceptos de dominios distintos. Devuelve su token. */
  user(opts: { plan?: "free" | "pro"; anonymous?: boolean; consent?: boolean; concepts?: number; locale?: string } = {}) {
    const id = this.uuid();
    const token = `token-${id}`;
    this.sessions.set(token, { id, is_anonymous: opts.anonymous ?? false });
    this.insert("profiles", [{
      id,
      plan: opts.plan ?? "free",
      timezone: "America/Argentina/Buenos_Aires",
      locale: opts.locale ?? "es",
      ai_consent_at: opts.consent === false ? null : this.now(),
      aim_skip_date: null,
    }]);
    const domains = ["biologia", "economia", "musica", "diseno", "historia", "fisica"];
    for (let i = 0; i < (opts.concepts ?? 4); i++) {
      this.insert("concepts", [{
        user_id: id,
        title: `Hallazgo ${i + 1}`,
        thesis: `Tesis del hallazgo ${i + 1}.`,
        principle: `Principio del hallazgo ${i + 1}.`,
        domain: domains[i % domains.length],
        status: "ready",
        distilled: true,
        source_type: "text",
        from_library: false,
      }]);
    }
    return { id, token };
  }

  /** Atiende un pedido como lo haría el stack local. */
  async handle(request: Request): Promise<Response> {
    const url = new URL(request.url);
    if (url.hostname === "fake.posthog") {
      const body = await request.json() as { batch: Array<{ event: string; distinct_id: string; properties: Row }> };
      this.events.push(...body.batch);
      return new Response("{}", { status: 200 });
    }
    if (url.hostname.endsWith("push.apple.com")) {
      this.apns.push({ device: url.pathname.split("/").pop()!, body: await request.json() });
      return new Response(null, { status: 200 });
    }
    if (url.pathname === "/auth/v1/user") {
      const token = (request.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
      const user = this.sessions.get(token);
      return user ? Response.json(user) : new Response("{}", { status: 401 });
    }
    if (url.pathname.startsWith("/rest/v1/rpc/")) return await this.handleRpc(url.pathname.slice("/rest/v1/rpc/".length), request);
    if (url.pathname.startsWith("/rest/v1/")) return await this.handleTable(url.pathname.slice("/rest/v1/".length), url, request);
    return new Response("not found", { status: 404 });
  }

  private callerId(request: Request): string | null {
    const token = (request.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
    return this.sessions.get(token)?.id ?? null;
  }

  private async handleRpc(fn: string, request: Request): Promise<Response> {
    const args = (await request.json().catch(() => ({}))) as Row;
    this.rpcCalls.push({ fn, args });
    const rpc = this.rpcs.get(fn);
    if (!rpc) return Response.json({ code: "PGRST202", message: `fake: falta la rpc ${fn}` }, { status: 404 });
    if (this.rpcDelayMs) await new Promise((r) => setTimeout(r, this.rpcDelayMs));
    try {
      const result = await rpc(args, { userId: this.callerId(request), db: this });
      return Response.json(result ?? null);
    } catch (error) {
      if (error instanceof DbRaise) return Response.json({ code: error.code, message: error.message }, { status: 400 });
      throw error;
    }
  }

  private async handleTable(name: string, url: URL, request: Request): Promise<Response> {
    const prefer = request.headers.get("Prefer") ?? "";
    const representation = prefer.includes("return=representation");
    const rows = this.table(name);
    const matching = () => rows.filter((row) => matches(row, url.searchParams));

    if (request.method === "GET" || request.method === "HEAD") {
      let result = matching();
      const order = url.searchParams.get("order");
      if (order) result = sortRows(result, order);
      const limit = url.searchParams.get("limit");
      if (limit) result = result.slice(0, Number(limit));
      const headers = new Headers({ "content-range": `0-${Math.max(result.length - 1, 0)}/${result.length}` });
      if (request.method === "HEAD") return new Response(null, { status: 200, headers });
      const out = result.map((r) => this.embed(name, url.searchParams.get("select") ?? "*", r));
      if ((request.headers.get("Accept") ?? "").includes("vnd.pgrst.object")) {
        if (out.length !== 1) return Response.json({ code: "PGRST116", message: "JSON object requested, multiple (or no) rows returned" }, { status: 406 });
        return Response.json(out[0], { headers });
      }
      return Response.json(out, { headers });
    }

    if (request.method === "POST") {
      const body = await request.json();
      const incoming = (Array.isArray(body) ? body : [body]) as Row[];
      const conflict = url.searchParams.get("on_conflict")?.split(",");
      const out: Row[] = [];
      for (const row of incoming) {
        const existing = conflict ? rows.find((r) => conflict.every((c) => r[c] === row[c])) : undefined;
        if (existing) {
          if (prefer.includes("resolution=merge-duplicates")) {
            Object.assign(existing, row);
            out.push(existing);
          } else if (!prefer.includes("resolution=ignore-duplicates")) {
            return Response.json({ code: "23505", message: "duplicate key value violates unique constraint" }, { status: 409 });
          }
          continue;
        }
        const pk = UNIQUE[name];
        if (pk && rows.some((r) => pk.every((c) => r[c] === row[c]))) {
          return Response.json({ code: "23505", message: "duplicate key value violates unique constraint" }, { status: 409 });
        }
        out.push(...this.insert(name, [row]));
      }
      return representation ? this.single(request, out) : new Response(null, { status: 201 });
    }

    if (request.method === "PATCH") {
      const patch = await request.json() as Row;
      const updated = matching();
      for (const row of updated) Object.assign(row, patch);
      return representation ? this.single(request, updated) : new Response(null, { status: 204 });
    }

    if (request.method === "DELETE") {
      const gone = matching();
      this.tables.set(name, rows.filter((r) => !gone.includes(r)));
      return representation ? this.single(request, gone) : new Response(null, { status: 204 });
    }
    return new Response("method", { status: 405 });
  }

  private single(request: Request, rows: Row[]): Response {
    if ((request.headers.get("Accept") ?? "").includes("vnd.pgrst.object")) {
      if (rows.length !== 1) return Response.json({ code: "PGRST116", message: "JSON object requested" }, { status: 406 });
      return Response.json(rows[0], { status: 201 });
    }
    return Response.json(rows, { status: 201 });
  }

  /** Los embeds que usan las funciones: los dos hallazgos y los proyectos de un gancho. */
  private embed(name: string, select: string, row: Row): Row {
    const copy = structuredClone(row);
    if (name !== "sparks" || !select.includes("concept_a:")) return copy;
    const concept = (id: string) => {
      const c = this.table("concepts").find((x) => x.id === id);
      return c ? { ...pick(c, ["id", "title", "thesis", "principle", "status", "distilled", "source_type", "from_library", "created_at"]), category: null } : null;
    };
    const project = (id: string | null) => {
      const p = id ? this.table("projects").find((x) => x.id === id) : null;
      return p ? { name: p.name } : null;
    };
    return {
      ...pick(copy, ["id", "title", "body", "mode", "status", "feedback", "project_id", "scheduled_for", "created_at", "aimed_project_id"]),
      project: project(copy.project_id ?? null),
      aimed: project(copy.aimed_project_id ?? null),
      concept_a: concept(copy.concept_lo),
      concept_b: concept(copy.concept_hi),
    };
  }

  /** Llama al handler con el token y el cuerpo, como la app. */
  async call(handler: (req: Request) => Promise<Response>, token: string | null, body: unknown = {}): Promise<{ status: number; body: Row }> {
    const headers: Record<string, string> = { "Content-Type": "application/json" };
    if (token) headers.Authorization = `Bearer ${token}`;
    const response = await handler(new Request("http://fake.functions/", { method: "POST", headers, body: JSON.stringify(body) }));
    const text = await response.text();
    return { status: response.status, body: text ? JSON.parse(text) : {} };
  }

  /** Espera los eventos que las funciones mandan en segundo plano. */
  async settle(): Promise<void> {
    await new Promise((r) => setTimeout(r, 0));
  }
}

/** Claves únicas que las funciones aprovechan (para los choques de upsert e insert). */
const UNIQUE: Record<string, string[]> = {
  weekly_summary_notices: ["user_id", "week_of"],
};

function pick(row: Row, keys: string[]): Row {
  return Object.fromEntries(keys.filter((k) => k in row).map((k) => [k, row[k]]));
}

const RESERVED = new Set(["select", "order", "limit", "offset", "on_conflict", "columns"]);

function matches(row: Row, params: URLSearchParams): boolean {
  for (const [column, raw] of params) {
    if (RESERVED.has(column)) continue;
    if (!filter(row[column], raw)) return false;
  }
  return true;
}

function filter(value: unknown, raw: string): boolean {
  if (raw.startsWith("not.")) return !filter(value, raw.slice(4));
  const dot = raw.indexOf(".");
  const op = raw.slice(0, dot);
  const arg = raw.slice(dot + 1);
  const text = value === null || value === undefined ? null : String(value);
  switch (op) {
    case "eq":
      return text === arg;
    case "neq":
      return text !== arg;
    case "is":
      return arg === "null" ? text === null : text === arg;
    case "in":
      return arg.replace(/^\(|\)$/g, "").split(",").map((v) => v.replace(/^"|"$/g, "")).includes(text ?? "");
    case "gt":
    case "gte":
    case "lt":
    case "lte": {
      if (text === null) return false;
      const cmp = compare(text, arg);
      return op === "gt" ? cmp > 0 : op === "gte" ? cmp >= 0 : op === "lt" ? cmp < 0 : cmp <= 0;
    }
    default:
      throw new Error(`fake: filtro ${op} sin implementar`);
  }
}

function compare(a: string, b: string): number {
  const na = Number(a), nb = Number(b);
  if (!Number.isNaN(na) && !Number.isNaN(nb)) return na - nb;
  return a < b ? -1 : a > b ? 1 : 0;
}

function sortRows(rows: Row[], order: string): Row[] {
  const keys = order.split(",").map((part) => {
    const [column, direction] = part.split(".");
    return { column, desc: direction === "desc" };
  });
  return [...rows].sort((x, y) => {
    for (const { column, desc } of keys) {
      const cmp = compare(String(x[column] ?? ""), String(y[column] ?? ""));
      if (cmp !== 0) return desc ? -cmp : cmp;
    }
    return 0;
  });
}

// ---------------------------------------------------------------
// RPC que imitan a las de las migraciones
// ---------------------------------------------------------------
function plan(db: FakeSupabase, userId: string): "guest" | "free" | "pro" {
  for (const session of db.sessions.values()) if (session.id === userId && session.is_anonymous) return "guest";
  return db.table("profiles").find((p) => p.id === userId)?.plan ?? "free";
}

/** plan_limits de las migraciones, solo los tipos que usan los tests. */
export const PLAN_LIMITS: Array<{ plan: string; kind: string; period: string; max_count: number; earned_every?: number }> = [
  { plan: "guest", kind: "capture", period: "day", max_count: 10 },
  { plan: "free", kind: "capture", period: "day", max_count: 30 },
  { plan: "pro", kind: "capture", period: "day", max_count: 200 },
  { plan: "free", kind: "distill", period: "month", max_count: 5 },
  { plan: "pro", kind: "distill", period: "month", max_count: 300 },
  { plan: "free", kind: "spark_extra", period: "day", max_count: 2, earned_every: 3 },
  { plan: "pro", kind: "spark_extra", period: "day", max_count: 10 },
  { plan: "free", kind: "stuck", period: "week", max_count: 1 },
  { plan: "pro", kind: "stuck", period: "day", max_count: 50 },
  { plan: "guest", kind: "aim_change", period: "day", max_count: 3 },
  { plan: "free", kind: "aim_change", period: "day", max_count: 3 },
  { plan: "pro", kind: "aim_change", period: "day", max_count: 3 },
  { plan: "guest", kind: "first_retry", period: "total", max_count: 2 },
  { plan: "free", kind: "first_retry", period: "total", max_count: 2 },
  { plan: "pro", kind: "first_retry", period: "total", max_count: 2 },
  { plan: "guest", kind: "concept_edit", period: "day", max_count: 30 },
  { plan: "free", kind: "concept_edit", period: "day", max_count: 30 },
  { plan: "pro", kind: "concept_edit", period: "day", max_count: 30 },
  { plan: "free", kind: "shared_hook_invite", period: "day", max_count: 5 },
  { plan: "pro", kind: "shared_hook_invite", period: "day", max_count: 10 },
  { plan: "free", kind: "shared_hook", period: "week", max_count: 3 },
  { plan: "pro", kind: "shared_hook", period: "day", max_count: 10 },
];

function consume(db: FakeSupabase, userId: string, kind: string): boolean {
  const limits = PLAN_LIMITS.filter((l) => l.plan === plan(db, userId) && l.kind === kind);
  if (!limits.length) return false;
  const saved = db.table("concepts").filter((c) => c.user_id === userId && !c.seed).length;
  for (const l of limits) {
    const cap = l.earned_every ? Math.min(l.max_count, Math.floor(saved / l.earned_every)) : l.max_count;
    if ((db.ledger.get(`${userId}|${kind}|${l.period}`) ?? 0) >= cap) return false;
  }
  for (const l of limits) {
    const key = `${userId}|${kind}|${l.period}`;
    db.ledger.set(key, (db.ledger.get(key) ?? 0) + 1);
  }
  return true;
}

function installStandardRpcs(db: FakeSupabase) {
  const r = db.rpcs;
  r.set("hit_rate_limit", () => true);
  r.set("effective_plan", ({ p_user }) => plan(db, p_user));
  r.set("user_clock", ({ p_user }) => [{
    local_date: TODAY,
    day_started_at: "2026-12-31T03:00:00Z",
    spark_due: true,
    next_spark_at: "2026-12-31T11:00:00Z",
    following_spark_at: "2027-01-01T11:00:00Z",
    timezone: "America/Argentina/Buenos_Aires",
    plan: plan(db, p_user),
  }]);
  r.set("consume_credit", ({ p_user, p_kind }) => consume(db, p_user, p_kind));
  r.set("refund_credit", ({ p_user, p_kind }) => {
    for (const [key, value] of db.ledger) {
      if (key.startsWith(`${p_user}|${p_kind}|`) && value > 0) {
        db.ledger.set(key, value - 1);
        return true;
      }
    }
    return false;
  });
  r.set("credit_status", (_args, ctx) => {
    const userId = ctx.userId!;
    return PLAN_LIMITS.filter((l) => l.plan === plan(db, userId)).map((l) => {
      const used = db.ledger.get(`${userId}|${l.kind}|${l.period}`) ?? 0;
      return { kind: l.kind, period: l.period, max_count: l.max_count, available: l.max_count, used, remaining: Math.max(l.max_count - used, 0) };
    });
  });
  r.set("concepts_saved_since", ({ p_user }) => db.table("concepts").filter((c) => c.user_id === p_user).length);
  r.set("spark_runway_days", () => 10);
  r.set("llm_spend_today", () => [{ user_usd: 0, global_usd: 0, user_cap: 0.05, global_cap: 20 }]);

  // El primer par sin usar de dos dominios distintos (pick_spark_pair y pick_project_pair).
  const pickPair = ({ p_user }: Row) => {
    const concepts = db.table("concepts").filter((c) => c.user_id === p_user).sort((a, b) => (a.id < b.id ? -1 : 1));
    for (let i = 0; i < concepts.length; i++) {
      for (let j = i + 1; j < concepts.length; j++) {
        const [a, b] = [concepts[i], concepts[j]];
        if (a.domain === b.domain) continue;
        const used = db.table("sparks").some((s) => s.user_id === p_user && s.concept_lo === a.id && s.concept_hi === b.id);
        if (!used) return [{ concept_lo: a.id, concept_hi: b.id, distance: 0.5, distance_percentile: 50, uses_library: false, candidates_count: 1 }];
      }
    }
    return [];
  };
  r.set("pick_spark_pair", pickPair);
  r.set("pick_project_pair", pickPair);

  r.set("create_spark", (a) => {
    const sparks = db.table("sparks");
    if (sparks.some((s) => s.user_id === a.p_user && s.concept_lo === a.p_concept_a && s.concept_hi === a.p_concept_b)) return null;
    if (a.p_mode === "daily" && sparks.some((s) => s.user_id === a.p_user && s.mode === "daily" && s.scheduled_for === a.p_scheduled_for)) return null;
    const [row] = db.insert("sparks", [{
      user_id: a.p_user,
      concept_lo: a.p_concept_a,
      concept_hi: a.p_concept_b,
      mode: a.p_mode,
      title: a.p_title,
      body: a.p_body,
      status: a.p_status ?? "pending",
      feedback: null,
      project_id: null,
      aimed_project_id: null,
      scheduled_for: a.p_scheduled_for,
    }]);
    return row.id;
  });

  r.set("set_project_aim", ({ p_project }, ctx) => {
    const projects = db.table("projects");
    const target = projects.find((p) => p.id === p_project && p.user_id === ctx.userId);
    if (!target) throw new DbRaise("not_found");
    for (const p of projects) if (p.user_id === ctx.userId) p.aimed_at = p.id === p_project ? db.now() : null;
    return null;
  });

  // claim_first_retry(): la regla de la migración, en un solo paso (JS no se intercala dentro de esta función).
  r.set("claim_first_retry", ({ p_user }) => {
    const statuses = db.table("sparks").filter((s) => s.user_id === p_user)
      .sort((a, b) => (a.created_at < b.created_at ? 1 : -1)).slice(0, 3).map((s) => s.status as string);
    if (!retryClaimAllowed(statuses, db.used(p_user, "first_retry"))) return false;
    return consume(db, p_user, "first_retry");
  });

  // claim_shared_hook(): la regla de la migración en un solo paso (como el `for update` de la base).
  r.set("claim_shared_hook", (a) => {
    const row = db.table("shared_hooks").find((h) => h.token === a.p_token);
    if (!row) return "not_found";
    if (row.inviter_id === a.p_user) return "own";
    const fresh = row.claimed_at && Date.parse(row.claimed_at) > Date.now() - 2 * 60_000;
    if (row.status === "ready" || (row.status === "generating" && fresh)) return "taken";
    if (Date.parse(row.expires_at) <= Date.now()) return "expired";
    Object.assign(row, {
      status: "generating",
      invitee_id: a.p_user,
      invitee_concept_id: a.p_concept,
      invitee_title: a.p_title,
      invitee_principle: a.p_principle,
      invitee_name: a.p_name,
      claimed_at: new Date().toISOString(),
    });
    return "claimed";
  });

  r.set("capture_concept", (a, ctx) => {
    const userId = ctx.userId!;
    if (!consume(db, userId, "capture")) throw new DbRaise("quota_exceeded");
    let category = db.table("categories").find((c) => c.user_id === userId && c.name === a.p_category);
    const created = !category;
    if (!category) [category] = db.insert("categories", [{ user_id: userId, name: a.p_category, domain: null }]);
    const [concept] = db.insert("concepts", [{
      user_id: userId,
      category_id: category.id,
      title: String(a.p_thesis).slice(0, 120),
      thesis: a.p_thesis,
      principle: null,
      status: "ready",
      distilled: false,
      source_type: a.p_source_type,
      source_url: a.p_source_url,
      from_library: false,
      domain: null,
    }]);
    return [{ concept_id: concept.id, category_id: category.id, category_created: created }];
  });
}

let patched = false;

/** El proveedor local nunca falla: con db.aiDown, el gateway compartido de las funciones responde un error de IA. */
async function patchGateway() {
  if (patched) return;
  patched = true;
  const { gateway } = await import("../_shared/ai/gateway.ts");
  const { AIError } = await import("../_shared/ai/types.ts");
  const provider = gateway().provider;
  const complete = provider.complete.bind(provider);
  provider.complete = (req, model) => current?.aiDown ? Promise.reject(new AIError("user_cap", "fake: IA caída")) : complete(req, model);
}

/** Importa el index.ts de una función con Deno.serve reemplazado y devuelve su handler. */
export async function loadHandler(name: string): Promise<(req: Request) => Promise<Response>> {
  const original = Deno.serve;
  let captured: ((req: Request) => Promise<Response>) | null = null;
  // deno-lint-ignore no-explicit-any
  (Deno as any).serve = (fn: (req: Request) => Promise<Response>) => {
    captured = fn;
    return { finished: Promise.resolve(), shutdown: () => Promise.resolve() };
  };
  try {
    await import(`../${name}/index.ts`);
  } finally {
    // deno-lint-ignore no-explicit-any
    (Deno as any).serve = original;
  }
  if (!captured) throw new Error(`${name} no llamó a Deno.serve`);
  await patchGateway();
  return captured;
}

/** Corre fn juntando lo que se loguea. Sirve para revisar que los logs no lleven contenido de la persona. */
export async function captureLogs<T>(fn: () => Promise<T>): Promise<{ result: T; logs: string[] }> {
  const logs: string[] = [];
  const saved = { log: console.log, warn: console.warn, error: console.error, info: console.info };
  const sink = (...args: unknown[]) => logs.push(args.map(String).join(" "));
  console.log = console.warn = console.error = console.info = sink;
  try {
    const result = await fn();
    await new Promise((r) => setTimeout(r, 0));
    return { result, logs };
  } finally {
    Object.assign(console, saved);
  }
}
