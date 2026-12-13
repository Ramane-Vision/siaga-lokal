import rateLimit from "@fastify/rate-limit";
import Fastify from "fastify";
import { expect, it } from "vitest";
import { TtlCache } from "./cache.js";
import type { Config } from "./config.js";
import type { MagmaClient } from "./magma/client.js";
import { registerMapLayerRoutes } from "./map_layer.js";
import { registerApiRoutes } from "./routes/api.js";

async function build() {
  const app = Fastify();
  await app.register(rateLimit, { max: 3, timeWindow: "1 minute" });
  registerApiRoutes(app, { cfg: {} as Config, cache: new TtlCache(1000), magma: {} as MagmaClient });
  registerMapLayerRoutes(app, (async () => new Response("", { status: 500 })) as unknown as typeof fetch);
  return app;
}

it("penolakan batas laju dikirim sebagai 429 beserta Retry-After, bukan 500", async () => {
  const app = await build();
  for (let i = 0; i < 3; i++) expect((await app.inject("/api/health")).statusCode).toBe(200);
  const res = await app.inject("/api/health");
  expect(res.statusCode).toBe(429);
  expect(res.headers["retry-after"]).toBeDefined();
});

it("ubin peta tidak menghabiskan jatah data lain", async () => {
  const app = await build();
  for (let i = 0; i < 20; i++) expect((await app.inject("/api/map-layer/wms")).statusCode).toBe(400);
  expect((await app.inject("/api/health")).statusCode).toBe(200);
});
