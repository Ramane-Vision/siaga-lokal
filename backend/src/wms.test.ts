import Fastify from "fastify";
import { describe, expect, it } from "vitest";

import { registerWmsRoutes, TILE_TTL_MS } from "./wms.js";

const MAP =
  "/api/wms?service=WMS&request=GetMap&layers=pmbgi%3Aga_rek&styles=&format=image%2Fpng&version=1.1.1&srs=EPSG%3A3857&width=256&height=256&bbox=0,0,100,100";

function app(fetcher: typeof fetch, now?: () => number) {
  const a = Fastify();
  registerWmsRoutes(a, { baseUrl: "https://contoh.test/data", fetcher, now });
  return a;
}

const png = () => new Response("gambar", { headers: { "content-type": "image/png" } });

describe("proxy WMS", () => {
  it("meneruskan ubin dan memakai cache sampai kedaluwarsa", async () => {
    const urls: string[] = [];
    let time = 0;
    const a = app((async (u: string) => (urls.push(u), png())) as typeof fetch, () => time);

    const first = await a.inject(MAP);
    await a.inject(MAP);
    expect(first.statusCode).toBe(200);
    expect(first.headers["cache-control"]).toBe("public, max-age=3600");
    expect(urls).toHaveLength(1);
    expect(urls[0]).toContain("https://contoh.test/data/api/public/geohazard/map-layer/wms?");

    time = TILE_TTL_MS + 1;
    await a.inject(MAP);
    expect(urls).toHaveLength(2);
  });

  it("menolak GetCapabilities, lapisan lain, dan ukuran berlebihan tanpa memanggil MAGMA", async () => {
    let calls = 0;
    const a = app((async () => (calls++, png())) as typeof fetch);
    for (const url of [
      "/api/wms?service=WMS&request=GetCapabilities",
      MAP.replace("ga_rek", "rahasia"),
      MAP.replace("width=256", "width=4096"),
      "/api/wms?request=GetLegendGraphic&layer=lain:layer",
    ]) {
      expect((await a.inject(url)).statusCode).toBe(400);
    }
    expect(calls).toBe(0);
  });

  it("galat XML dan 429 dari MAGMA tidak di-cache", async () => {
    let status = 200;
    const a = app((async () => new Response("<x/>", { status, headers: { "content-type": "text/xml" } })) as typeof fetch);
    expect((await a.inject(MAP)).statusCode).toBe(502);
    status = 429;
    expect((await a.inject(MAP)).statusCode).toBe(429);
  });
});
