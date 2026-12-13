import Fastify from "fastify";
import { describe, expect, it, vi } from "vitest";
import { registerMapLayerRoutes } from "./map_layer.js";

const png = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

async function makeApp(fetchImpl: typeof fetch) {
  const app = Fastify({ logger: false });
  registerMapLayerRoutes(app, fetchImpl);
  await app.ready();
  return app;
}

function getMap(layer = "pmbgi:KRB_GA_2023_KSP", bbox = "12240000,-1000000,12300000,-900000") {
  const q = new URLSearchParams({
    service: "WMS",
    request: "GetMap",
    version: "1.1.1",
    layers: layer,
    styles: "",
    format: "image/png",
    srs: "EPSG:3857",
    transparent: "true",
    width: "256",
    height: "256",
    bbox,
  });
  return `/api/map-layer/wms?${q}`;
}

function getLegend(layer = "pmbgi:KRB_GA_2023_KSP") {
  const q = new URLSearchParams({
    service: "WMS",
    request: "GetLegendGraphic",
    version: "1.1.1",
    layer,
    format: "image/png",
  });
  return `/api/map-layer/wms?${q}`;
}

describe("MAGMA WMS image proxy", () => {
  it("fetches an allowed map tile from the fixed MAGMA host and caches the PNG", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockResolvedValue(new Response(png, { headers: { "content-type": "image/png" } }));
    const app = await makeApp(fetchImpl);
    try {
      const first = await app.inject({ method: "GET", url: getMap() });
      const second = await app.inject({ method: "GET", url: getMap() });
      expect(first.statusCode).toBe(200);
      expect(first.headers["content-type"]).toContain("image/png");
      expect(first.rawPayload).toEqual(png);
      expect(second.rawPayload).toEqual(png);
      expect(fetchImpl).toHaveBeenCalledTimes(1);
      const [url, options] = fetchImpl.mock.calls[0]!;
      expect(String(url)).toMatch(/^https:\/\/vsi\.esdm\.go\.id\/data\/api\/public\/geohazard\/map-layer\/wms\?/);
      expect(String(url)).toContain("layers=pmbgi%3AKRB_GA_2023_KSP");
      expect((options as RequestInit).headers).not.toHaveProperty("Origin");
    } finally {
      await app.close();
    }
  });

  it("rejects unknown layers and invalid map bounds without contacting MAGMA", async () => {
    const fetchImpl = vi.fn<typeof fetch>();
    const app = await makeApp(fetchImpl);
    try {
      expect((await app.inject({ method: "GET", url: getMap("pmbgi:private_or_arbitrary") })).statusCode).toBe(400);
      expect((await app.inject({ method: "GET", url: getMap("pmbgi:KRB_GA_2023_KSP", "99999999,0,100000000,1") })).statusCode).toBe(400);
      expect(fetchImpl).not.toHaveBeenCalled();
    } finally {
      await app.close();
    }
  });

  it("proxies the legend image for an allowlisted layer", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockResolvedValue(new Response(png, { headers: { "content-type": "image/png" } }));
    const app = await makeApp(fetchImpl);
    try {
      const response = await app.inject({ method: "GET", url: getLegend("pmbgi:ga_rek") });
      expect(response.statusCode).toBe(200);
      expect(response.rawPayload).toEqual(png);
      expect(String(fetchImpl.mock.calls[0]![0])).toContain("request=GetLegendGraphic");
      expect(String(fetchImpl.mock.calls[0]![0])).toContain("layer=pmbgi%3Aga_rek");
    } finally {
      await app.close();
    }
  });

  it("returns a controlled gateway error if MAGMA sends a WMS error document", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockResolvedValue(new Response("<ServiceException>denied</ServiceException>", {
      status: 200,
      headers: { "content-type": "application/xml" },
    }));
    const app = await makeApp(fetchImpl);
    try {
      const response = await app.inject({ method: "GET", url: getMap("pmbgi:KRB_GA_2023_KSP", "12250000,-1000000,12310000,-900000") });
      expect(response.statusCode).toBe(502);
      expect(response.json()).toEqual({ error: "Lapisan peta MAGMA belum tersedia" });
    } finally {
      await app.close();
    }
  });
});
