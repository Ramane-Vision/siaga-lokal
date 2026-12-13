import { mkdtemp, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import Fastify from "fastify";
import { afterEach, describe, expect, it, vi } from "vitest";
import { registerMapLayerRoutes } from "./map_layer.js";

const png = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10, 1, 2, 3]);
const okFetch = () => vi.fn(async () => new Response(png, { status: 200, headers: { "content-type": "image/png" } }));
const failFetch = () => vi.fn(async () => new Response("Request Rejected", { status: 403, headers: { "content-type": "text/html" } }));

async function makeApp(fetchImpl: typeof fetch, cacheDir?: string) {
  const app = Fastify({ logger: false });
  registerMapLayerRoutes(app, fetchImpl, { cacheDir });
  await app.ready();
  return app;
}

function tile(layer: string, bbox: string) {
  const q = new URLSearchParams({
    service: "WMS", request: "GetMap", version: "1.1.1", layers: layer, styles: "", format: "image/png",
    srs: "EPSG:3857", transparent: "true", width: "256", height: "256", bbox,
  });
  return `/api/map-layer/wms?${q}`;
}

const dirs: string[] = [];
afterEach(async () => {
  vi.useRealTimers();
  while (dirs.length) await rm(dirs.pop()!, { recursive: true, force: true });
});
const newDir = async () => {
  const d = await mkdtemp(path.join(tmpdir(), "magma-tiles-"));
  dirs.push(d);
  return d;
};

describe("ubin MAGMA tersimpan", () => {
  it("menyimpan ubin ke disk dan tetap melayaninya, berlabel waktu ambil, saat MAGMA gagal", async () => {
    const dir = await newDir();
    const url = tile("pmbgi:ga_rek", "12250000,-880000,12335000,-800000");

    const first = await (await makeApp(okFetch() as unknown as typeof fetch, dir)).inject(url);
    expect(first.statusCode).toBe(200);
    expect(first.headers["x-cache"]).toBe("miss");
    const fetchedAt = first.headers["x-siaga-fetched-at"] as string;
    expect(Number.isNaN(Date.parse(fetchedAt))).toBe(false);
    expect(await readdir(dir)).toHaveLength(1);

    // Dua jam kemudian MAGMA menolak: ubin tersimpan tetap dilayani dan ditandai tersimpan (stale).
    vi.useFakeTimers({ toFake: ["Date"] });
    vi.setSystemTime(Date.now() + 2 * 3600_000);
    const down = failFetch();
    const app = await makeApp(down as unknown as typeof fetch, dir);
    const stale = await app.inject(url);
    expect(stale.statusCode).toBe(200);
    expect(stale.headers["x-cache"]).toBe("stale");
    expect(stale.headers["x-siaga-fetched-at"]).toBe(fetchedAt);
    expect(stale.rawPayload.equals(png)).toBe(true);
    expect(down).toHaveBeenCalledTimes(1);

    // Aplikasi menanyakan apakah lapisan ini baru saja dilayani dari simpanan.
    const status = await app.inject("/api/map-layer/saved-status?layer=pmbgi:ga_rek");
    expect(status.json()).toEqual({ saved: true, fetched_at: fetchedAt });
    const other = await app.inject("/api/map-layer/saved-status?layer=pmbgi:zkgt_indonesia");
    expect(other.json()).toEqual({ saved: false, fetched_at: null });

    // Setelah satu kegagalan, MAGMA tidak ditanya lagi dalam jeda 30 detik.
    const again = await app.inject(url);
    expect(again.headers["x-cache"]).toBe("stale");
    expect(down).toHaveBeenCalledTimes(1);
  });

  it("ubin tersimpan yang masih segar dilayani tanpa menghubungi MAGMA", async () => {
    const dir = await newDir();
    const url = tile("pmbgi:krb_gempa_bumi_indonesia", "12250000,-880000,12335000,-800000");
    await (await makeApp(okFetch() as unknown as typeof fetch, dir)).inject(url);
    const spy = okFetch();
    const res = await (await makeApp(spy as unknown as typeof fetch, dir)).inject(url);
    expect(res.statusCode).toBe(200);
    expect(res.headers["x-cache"]).toBe("hit");
    expect(spy).not.toHaveBeenCalled();
  });

  it("tanpa simpanan dan MAGMA gagal: 502, lalu MAGMA dijeda; legenda tetap boleh diminta", async () => {
    const down = failFetch();
    const app = await makeApp(down as unknown as typeof fetch);
    expect((await app.inject(tile("pmbgi:zkgt_indonesia", "1,1,2,2"))).statusCode).toBe(502);
    expect((await app.inject(tile("pmbgi:zkgt_indonesia", "3,3,4,4"))).statusCode).toBe(502);
    expect(down).toHaveBeenCalledTimes(1);

    const legend = await app.inject("/api/map-layer/wms?service=WMS&request=GetLegendGraphic&version=1.1.1&layer=pmbgi:zkgt_indonesia&format=image/png");
    expect(legend.statusCode).toBe(502);
    expect(down).toHaveBeenCalledTimes(2); // legenda tidak ikut dijeda: tetap menghubungi MAGMA
  });

  it("batas ubin yang berbeda di bawah satu milimeter memakai kunci cache yang sama", async () => {
    const spy = okFetch();
    const app = await makeApp(spy as unknown as typeof fetch);
    await app.inject(tile("pmbgi:peta_potensi_tsunami_indonesia", "100.0000001,200,300,400"));
    await app.inject(tile("pmbgi:peta_potensi_tsunami_indonesia", "100.0000002,200,300,400"));
    expect(spy).toHaveBeenCalledTimes(1);
  });

  it("saved-status menolak lapisan yang tidak dikenal", async () => {
    const app = await makeApp(okFetch() as unknown as typeof fetch);
    expect((await app.inject("/api/map-layer/saved-status?layer=pmbgi:rahasia")).statusCode).toBe(400);
    expect((await app.inject("/api/map-layer/saved-status")).statusCode).toBe(400);
  });
});
