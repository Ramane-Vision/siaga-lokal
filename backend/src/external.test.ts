import Fastify from "fastify";
import { describe, expect, it } from "vitest";
import { TtlCache } from "./cache.js";
import { projectBmkg, projectWeather, registerExternalRoutes } from "./external.js";

const quake = {
  DateTime: "2026-12-12T10:00:00+00:00",
  Coordinates: "-7.50,112.30",
  Magnitude: "5.1",
  Wilayah: "Laut X",
  Potensi: "Tidak berpotensi tsunami",
};

function app(fetcher: typeof fetch, env: NodeJS.ProcessEnv = {}) {
  const a = Fastify();
  registerExternalRoutes(a, { cache: new TtlCache(1_800_000), fetcher, env });
  return a;
}

describe("sumber luar", () => {
  it("memproyeksikan koordinat BMKG dan 15 gempa signifikan serta dirasakan", () => {
    const r = projectBmkg(
      { Infogempa: { gempa: quake } },
      { Infogempa: { gempa: Array(18).fill(quake) } },
      { Infogempa: { gempa: Array(18).fill(quake) } },
    );
    expect(r.terbaru?.wilayah).toBe("Laut X");
    expect(r.terbaru?.potensi).toBe("Tidak berpotensi tsunami");
    expect(r.terbaru).toMatchObject({ lat: -7.5, lng: 112.3 });
    expect(r.signifikan).toHaveLength(15);
    expect(r.signifikan[0]).toMatchObject({ lat: -7.5, lng: 112.3 });
    expect(r.dirasakan).toHaveLength(15);
  });

  it("menolak respons BMKG kosong", () => {
    expect(() => projectBmkg({}, {}, {})).toThrow();
  });

  it("memilih jam mulai sekarang tiap 3 jam", () => {
    const time = Array.from({ length: 48 }, (_, i) => new Date(Date.UTC(2026, 11, 13, i)).toISOString().slice(0, 16));
    const r = projectWeather(
      { utc_offset_seconds: 0, hourly: { time, precipitation: time.map((_, i) => i) } },
      Date.UTC(2026, 11, 13, 5, 30),
    );
    expect(r.jam).toHaveLength(8);
    expect(r.jam[0]).toMatchObject({ waktu_lokal: "2026-12-13T05:00", hujan_mm: 5, angin_kmh: null });
    expect(r.jam[1]!.hujan_mm).toBe(8);
  });

  it("menjawab 503 bila sumber gagal", async () => {
    const res = await app((async () => new Response("x", { status: 500 })) as typeof fetch).inject("/api/bmkg/quakes");
    expect(res.statusCode).toBe(503);
  });

  it("tetap menampilkan feed BMKG yang tersedia bila salah satu feed gagal", async () => {
    const fetcher = (async (input: string | URL | Request) => {
      const url = String(input);
      if (url.endsWith("gempaterkini.json")) return new Response("upstream error", { status: 503 });
      const body = url.endsWith("autogempa.json")
        ? { Infogempa: { gempa: quake } }
        : { Infogempa: { gempa: [quake] } };
      return new Response(JSON.stringify(body), { status: 200, headers: { "content-type": "application/json" } });
    }) as typeof fetch;
    const res = await app(fetcher).inject("/api/bmkg/quakes");
    expect(res.statusCode).toBe(200);
    expect(res.json().data.terbaru.lat).toBe(-7.5);
    expect(res.json().data.signifikan).toEqual([]);
    expect(res.json().data.dirasakan).toHaveLength(1);
  });

  it("memvalidasi koordinat cuaca", async () => {
    const res = await app(fetch).inject("/api/weather?lat=50&lng=0");
    expect(res.statusCode).toBe(400);
  });

  it("bisa dimatikan lewat env", async () => {
    const a = app(fetch, { ENABLE_BMKG: "false", ENABLE_OPENMETEO: "false" });
    expect((await a.inject("/api/bmkg/quakes")).statusCode).toBe(404);
    expect((await a.inject("/api/weather?lat=-7&lng=110")).statusCode).toBe(404);
  });
});
