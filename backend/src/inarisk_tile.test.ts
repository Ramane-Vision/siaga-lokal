import { mkdtemp, rm, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import Fastify from "fastify";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { inariskUpstreamUrl, registerInariskTileRoutes } from "./inarisk_tile.js";

const png = Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), Buffer.from("data")]);
let dir: string;
beforeEach(async () => {
  dir = await mkdtemp(path.join(os.tmpdir(), "inarisk-"));
});
afterEach(async () => {
  await rm(dir, { recursive: true, force: true });
});

async function makeApp(fetchImpl: typeof fetch, now?: () => number) {
  const app = Fastify({ logger: false });
  registerInariskTileRoutes(app, { fetchImpl, cacheDir: dir, now });
  await app.ready();
  return app;
}
const ok = () => new Response(png, { headers: { "content-type": "image/png" } });
const url = (layer = "INDEKS_BAHAYA_GUNUNGAPI", z = 9, x = 100, y = 200) => `/api/inarisk/tile?layer=${layer}&z=${z}&x=${x}&y=${y}`;

describe("cache ubin InaRISK", () => {
  it("mengambil dari host BNPB tetap dan melayani ubin berikutnya dari cache", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockImplementation(async () => ok());
    const app = await makeApp(fetchImpl);
    const first = await app.inject({ method: "GET", url: url() });
    const second = await app.inject({ method: "GET", url: url() });
    expect(first.statusCode).toBe(200);
    expect(first.headers["x-cache"]).toBe("miss");
    expect(second.headers["x-cache"]).toBe("hit");
    expect(fetchImpl).toHaveBeenCalledTimes(1);
    expect(String(fetchImpl.mock.calls[0]![0])).toMatch(/^https:\/\/gis\.bnpb\.go\.id\/server\/rest\/services\/inarisk\/layer_bahaya_letusan_gunungapi\/MapServer\/export\?/);
  });

  it("gempa bumi memakai fungsi render bernama di ImageServer", () => {
    const u = new URL(inariskUpstreamUrl("INDEKS_BAHAYA_GEMPABUMI", 9, 100, 200));
    expect(u.pathname).toMatch(/layer_bahaya_gempabumi\/ImageServer\/exportImage$/);
    expect(u.searchParams.get("renderingRule")).toBe('{"rasterFunction":"layer_bahaya_gempabumi"}');
  });

  it("menolak lapisan, zoom, dan koordinat di luar daftar", async () => {
    const fetchImpl = vi.fn<typeof fetch>();
    const app = await makeApp(fetchImpl);
    for (const u of [
      url("LAIN"),
      url("constructor"),
      url("__proto__"),
      url("INDEKS_BAHAYA_GUNUNGAPI", 20),
      url("INDEKS_BAHAYA_GUNUNGAPI", 3, 9, 0),
      "/api/inarisk/tile?layer=../../x&z=1&x=0&y=0",
    ]) {
      expect((await app.inject({ method: "GET", url: u })).statusCode).toBe(400);
    }
    expect(fetchImpl).not.toHaveBeenCalled();
  });

  it("melayani cache usang saat BNPB gagal, dan 502 bila belum pernah ada", async () => {
    let t = 1_000_000;
    const fetchImpl = vi.fn<typeof fetch>().mockImplementationOnce(async () => ok()).mockRejectedValue(new Error("timeout"));
    const app = await makeApp(fetchImpl, () => t);
    expect((await app.inject({ method: "GET", url: url() })).statusCode).toBe(200);
    t += 25 * 3600_000;
    const stale = await app.inject({ method: "GET", url: url() });
    expect(stale.statusCode).toBe(200);
    expect(stale.headers["x-cache"]).toBe("stale");
    expect((await app.inject({ method: "GET", url: url("INDEKS_BAHAYA_TSUNAMI") })).statusCode).toBe(502);
  });

  it("tidak mengulang permintaan ke BNPB selama masa jeda setelah gagal", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockRejectedValue(new Error("down"));
    const app = await makeApp(fetchImpl, () => 5_000_000);
    await app.inject({ method: "GET", url: url() });
    await app.inject({ method: "GET", url: url() });
    expect(fetchImpl).toHaveBeenCalledTimes(1);
  });

  it("menolak balasan bukan PNG", async () => {
    const fetchImpl = vi.fn<typeof fetch>().mockResolvedValue(new Response("<html>", { headers: { "content-type": "text/html" } }));
    const app = await makeApp(fetchImpl);
    expect((await app.inject({ method: "GET", url: url() })).statusCode).toBe(502);
  });

  it("memakai ubin dari disk setelah restart", async () => {
    await writeFile(path.join(dir, "INDEKS_BAHAYA_GUNUNGAPI_9_100_200.png"), png);
    const fetchImpl = vi.fn<typeof fetch>();
    const app = await makeApp(fetchImpl);
    const res = await app.inject({ method: "GET", url: url() });
    expect(res.statusCode).toBe(200);
    expect(res.headers["x-cache"]).toBe("hit");
    expect(fetchImpl).not.toHaveBeenCalled();
  });
});
