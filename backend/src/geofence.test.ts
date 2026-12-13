import Fastify from "fastify";
import { describe, expect, it } from "vitest";
import { TtlCache } from "./cache.js";
import { arahKe, nearbyVolcanoes, parseRadiusKm, registerGeofenceRoutes, volcanoDistances } from "./geofence.js";

const list = [
  { ga_code: "MER", ga_nama_gapi: "Merapi", ga_status: 3, ga_lat_gapi: -7.542, ga_lon_gapi: 110.442 },
  { ga_code: "XXX", ga_nama_gapi: "Normal", ga_status: 1, ga_lat_gapi: -7.5, ga_lon_gapi: 110.4 },
  { ga_code: "AWU", ga_nama_gapi: "Awu", ga_status: 3, ga_lat_gapi: 3.689, ga_lon_gapi: 125.447 },
];
const report = { data: [{ laporan_terakhir: { tanggal: "2026-12-12", rekomendasi: "radius 3 km; Sungai Bebeng maksimal 7 km." } }] };

describe("geofence", () => {
  it("jarak ke semua gunung, termasuk level I, terdekat dulu dan dibulatkan 0,1 km", () => {
    const d = volcanoDistances(list, -7.55, 110.45);
    expect(d.map((x) => x.nama)).toEqual(["Merapi", "Normal", "Awu"]);
    expect(d[0].jarak_km).toBeLessThan(3);
    expect(d[1].jarak_km).toBeGreaterThan(5);
    expect(Number.isInteger(d[2].jarak_km * 10)).toBe(true);
  });

  it("arah mata angin delapan penjuru", () => {
    expect(arahKe(0, 100, 1, 100)).toBe("utara");
    expect(arahKe(0, 100, 0, 101)).toBe("timur");
    expect(arahKe(0, 100, -1, 100)).toBe("selatan");
    expect(arahKe(0, 100, 0, 99)).toBe("barat");
    expect(arahKe(0, 100, 1, 101)).toBe("timur laut");
    expect(arahKe(0, 100, -1, 99)).toBe("barat daya");
  });

  it("jarak mengabaikan entri tanpa kode atau koordinat", () => {
    expect(volcanoDistances([{ ga_code: "AB", ga_nama_gapi: "X", ga_lat_gapi: 1, ga_lon_gapi: 1 }, { ga_code: "ABC", ga_nama_gapi: "Y" }], 0, 100)).toEqual([]);
  });

  it("mengambil jarak terjauh dan mengabaikan jarak tepi sungai dalam meter", () => {
    expect(parseRadiusKm("sejauh 13 km, 500 meter dari tepi sungai, hingga 17 km dari puncak")).toBe(17);
    expect(parseRadiusKm("dalam radius 4 kilometer dari kawah")).toBe(4);
    expect(parseRadiusKm("radius 500 meter dari kawah")).toBe(0.5);
    expect(parseRadiusKm("jarak 1,5 km")).toBe(1.5);
    expect(parseRadiusKm("tidak mendekati kawah, amplitudo 3 mm, tinggi 2968 mdpl")).toBeNull();
  });

  it("hanya gunung level II ke atas dalam 100 km", () => {
    expect(nearbyVolcanoes(list, -7.48, 110.22).map((v) => v.kode)).toEqual(["MER"]);
  });

  it("menyusun zona; gunung tanpa laporan tetap tampil tanpa radius", async () => {
    let fail = false;
    const app = Fastify();
    registerGeofenceRoutes(app, {
      cache: new TtlCache(1_800_000),
      gapMs: 0,
      magma: {
        getJson: (async (p: string) => {
          if (p.endsWith("/list")) return list;
          if (fail) throw new Error("x");
          return report;
        }) as never,
      },
    });
    const ok = (await app.inject("/api/geofence?lat=-7.48&lng=110.22")).json();
    expect(ok.data.zona[0]).toMatchObject({ kode: "MER", radius_km: 7, tanggal: "2026-12-12" });
    fail = true;
    const gagal = (await app.inject("/api/geofence?lat=3.6&lng=125.4")).json();
    expect(gagal.data.zona[0]).toMatchObject({ kode: "AWU", radius_km: null });
  });

  it("dalam satu jam MAGMA tidak dipanggil ulang untuk permintaan yang sama", async () => {
    let now = 0;
    let calls = 0;
    const app = Fastify();
    registerGeofenceRoutes(app, {
      cache: new TtlCache(7_200_000, () => now),
      gapMs: 0,
      magma: {
        getJson: (async (p: string) => {
          calls++;
          return p.endsWith("/list")
            ? [{ ga_code: "MER", ga_nama_gapi: "Merapi", ga_status: 2, ga_lat_gapi: -7.542, ga_lon_gapi: 110.442 }]
            : { data: [{ laporan_terakhir: { rekomendasi: "Radius 7 km", tanggal: "2026-12-13" } }] };
        }) as never,
      },
    });
    const url = "/api/geofence?lat=-7.48&lng=110.22";
    await app.inject(url);
    const setelahPertama = calls;
    now = 59 * 60_000;
    const lagi = (await app.inject(url)).json();
    expect(calls).toBe(setelahPertama);
    expect(lagi.meta.stale).toBe(false);
    now = 61 * 60_000;
    await app.inject(url);
    expect(calls).toBeGreaterThan(setelahPertama);
  });

  it("data sehat tidak berlabel lama dan level diperbarui setelah batas stale", async () => {
    let now = 0;
    let level = 2;
    const app = Fastify();
    registerGeofenceRoutes(app, {
      cache: new TtlCache(7_200_000, () => now),
      gapMs: 0,
      magma: {
        getJson: (async (p: string) =>
          p.endsWith("/list")
            ? [{ ga_code: "MER", ga_nama_gapi: "Merapi", ga_status: level, ga_lat_gapi: -7.542, ga_lon_gapi: 110.442 }]
            : { data: [{ laporan_terakhir: { rekomendasi: "Radius 7 km", tanggal: "2026-12-13" } }] }) as never,
      },
    });
    const url = "/api/geofence?lat=-7.48&lng=110.22";
    expect((await app.inject(url)).json().data.zona[0].level).toBe(2);
    level = 3;
    now = 3_660_000; // 61 menit: lewat TTL sekali-per-jam
    const sesudah = (await app.inject(url)).json();
    expect(sesudah.meta.stale).toBe(false);
    expect(sesudah.data.zona[0].level).toBe(3);
  });
});
