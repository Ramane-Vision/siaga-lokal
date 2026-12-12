import Fastify from "fastify";
import { describe, expect, it } from "vitest";
import { CACHE_CONTROL, etagOf, matchesIfNoneMatch, registerHttpCache } from "./http-cache.js";

async function build(body: unknown = { ok: 1 }) {
  const app = Fastify();
  registerHttpCache(app);
  app.get("/api/risk", async () => body);
  app.get("/api/safe-points", async () => body);
  app.get("/api/health", async () => ({ ok: true }));
  app.get("/api/gagal", async (_r, reply) => reply.code(503).send({ error: "x" }));
  app.post("/api/risk", async () => ({ ok: 1 }));
  return app;
}

describe("http-cache", () => {
  it("memberi ETag dan Cache-Control private pada /api/risk dan /api/safe-points", async () => {
    const app = await build();
    for (const url of ["/api/risk?lat=-7.5&lng=110.4", "/api/safe-points?lat=-7.5&lng=110.4"]) {
      const r = await app.inject({ url });
      expect(r.statusCode).toBe(200);
      expect(r.headers.etag).toMatch(/^"[\w-]+"$/);
      expect(r.headers["cache-control"]).toBe(CACHE_CONTROL);
      expect(CACHE_CONTROL).toContain("private"); // koordinat ada di URL
    }
  });

  it("membalas 304 tanpa badan bila If-None-Match cocok", async () => {
    const app = await build();
    const first = await app.inject({ url: "/api/risk?lat=1&lng=2" });
    const again = await app.inject({ url: "/api/risk?lat=1&lng=2", headers: { "if-none-match": String(first.headers.etag) } });
    expect(again.statusCode).toBe(304);
    expect(again.body).toBe("");
    expect(again.headers.etag).toBe(first.headers.etag);
  });

  it("badan berubah -> ETag berubah -> 200 penuh", async () => {
    const a = await build({ v: 1 });
    const b = await build({ v: 2 });
    const etagA = String((await a.inject({ url: "/api/risk" })).headers.etag);
    const r = await b.inject({ url: "/api/risk", headers: { "if-none-match": etagA } });
    expect(r.statusCode).toBe(200);
    expect(r.json()).toEqual({ v: 2 });
  });

  it("tidak menyentuh endpoint lain, metode selain GET, atau respons galat", async () => {
    const app = await build();
    expect((await app.inject({ url: "/api/health" })).headers.etag).toBeUndefined();
    expect((await app.inject({ method: "POST", url: "/api/risk" })).headers.etag).toBeUndefined();
    const err = await app.inject({ url: "/api/gagal" });
    expect(err.statusCode).toBe(503);
    expect(err.headers.etag).toBeUndefined();
  });

  it("If-None-Match: daftar, W/ lemah, dan *", () => {
    const e = etagOf("a");
    expect(matchesIfNoneMatch(`"lain", ${e}`, e)).toBe(true);
    expect(matchesIfNoneMatch(`W/${e}`, e)).toBe(true);
    expect(matchesIfNoneMatch("*", e)).toBe(true);
    expect(matchesIfNoneMatch('"lain"', e)).toBe(false);
    expect(matchesIfNoneMatch(undefined, e)).toBe(false);
  });
});
