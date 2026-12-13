/**
 * Lingkaran bahaya gunung api. Pusat = koordinat puncak dari MAGMA, radius = jarak TERJAUH yang
 * disebut dalam rekomendasi laporan aktivitas (VAR) terakhir. Teks rekomendasi diteruskan utuh
 * karena bahaya sebenarnya bisa mengikuti sektor dan sungai, bukan lingkaran.
 */
import type { FastifyInstance } from "fastify";
import { z } from "zod";
import type { TtlCache } from "./cache.js";
import { htmlToText } from "./latest.js";
import type { MagmaClient } from "./magma/client.js";
import { envelope } from "./meta.js";

const NEARBY_KM = 100;
const MAX_VOLCANOES = 5;
// Keduanya tidak boleh melebihi STALE_AFTER (bawaan 30 menit): kalau lebih lama, data sehat tampil
// sebagai "data lama" dan perubahan level gunung terlambat sampai ke lingkaran.
export const LIST_TTL_MS = 15 * 60_000;
export const VAR_TTL_MS = 30 * 60_000;

const locationQuery = z.object({
  lat: z.coerce.number().min(-11.5).max(6.5),
  lng: z.coerce.number().min(94.5).max(141.5),
});

type Obj = Record<string, unknown>;
const obj = (v: unknown): Obj => (v && typeof v === "object" ? (v as Obj) : {});

/** Jarak terjauh: semua angka "km/kilometer", atau "radius N meter". Null bila teks tidak menyebutnya. */
export function parseRadiusKm(text: string): number | null {
  const found: number[] = [];
  const add = (s: string | undefined, scale: number) => {
    const v = Number((s ?? "").replace(",", ".")) * scale;
    if (Number.isFinite(v) && v > 0 && v <= 30) found.push(v);
  };
  for (const m of text.matchAll(/(\d+(?:[.,]\d+)?)\s*(?:km|kilometer)\b/gi)) add(m[1], 1);
  for (const m of text.matchAll(/radius\s+(\d+)\s*(?:m|meter)\b/gi)) add(m[1], 0.001);
  return found.length ? Math.max(...found) : null;
}

export function distanceKm(aLat: number, aLng: number, bLat: number, bLng: number): number {
  const rad = Math.PI / 180;
  const h =
    Math.sin(((bLat - aLat) * rad) / 2) ** 2 +
    Math.cos(aLat * rad) * Math.cos(bLat * rad) * Math.sin(((bLng - aLng) * rad) / 2) ** 2;
  return 12742 * Math.asin(Math.sqrt(h));
}

/** Gunung berlevel II ke atas di sekitar titik, terdekat dulu. */
export function nearbyVolcanoes(list: unknown, lat: number, lng: number) {
  return (Array.isArray(list) ? list : [])
    .map(obj)
    .map((v) => ({
      kode: String(v.ga_code ?? ""),
      nama: String(v.ga_nama_gapi ?? ""),
      level: Number(v.ga_status),
      lat: Number(v.ga_lat_gapi),
      lng: Number(v.ga_lon_gapi),
    }))
    .filter((v) => /^[A-Z]{3}$/.test(v.kode) && v.level >= 2 && Number.isFinite(v.lat) && Number.isFinite(v.lng))
    .map((v) => ({ v, d: distanceKm(lat, lng, v.lat, v.lng) }))
    .filter((x) => x.d <= NEARBY_KM)
    .sort((a, b) => a.d - b.d)
    .slice(0, MAX_VOLCANOES)
    .map((x) => x.v);
}

export function projectReport(body: unknown) {
  const data = obj(body).data;
  const report = obj(obj(Array.isArray(data) ? data[0] : undefined).laporan_terakhir);
  const rekomendasi = htmlToText(report.rekomendasi);
  return {
    radius_km: parseRadiusKm(rekomendasi),
    rekomendasi,
    tanggal: typeof report.tanggal === "string" ? report.tanggal : null,
  };
}

export function registerGeofenceRoutes(
  app: FastifyInstance,
  deps: { cache: TtlCache; magma: Pick<MagmaClient, "getJson">; gapMs?: number },
): void {
  const { cache, magma, gapMs = 3000 } = deps;

  // Panggilan ke MAGMA diantrekan berjarak minimal 3 detik.
  let queue: Promise<unknown> = Promise.resolve();
  function spaced<T>(load: () => Promise<T>): Promise<T> {
    const run = queue.then(load);
    queue = run.catch(() => {}).then(() => new Promise((r) => setTimeout(r, gapMs)));
    return run;
  }

  app.get("/api/geofence", async (req, reply) => {
    const q = locationQuery.safeParse(req.query);
    if (!q.success) return reply.code(400).send({ error: "lat/lng tidak valid (wilayah Indonesia)" });
    try {
      const list = await cache.get("volcano:list", LIST_TTL_MS, () =>
        spaced(() => magma.getJson<unknown>("/api/v2/volcano/list")),
      );
      const zona = [];
      let oldest = list.fetchedAt;
      let stale = list.stale;
      for (const v of nearbyVolcanoes(list.value, q.data.lat, q.data.lng)) {
        try {
          const r = await cache.get(`var:${v.kode}`, VAR_TTL_MS, () =>
            spaced(async () => projectReport(await magma.getJson<unknown>(`/api/v2/volcano/var/${v.kode}`))),
          );
          oldest = Math.min(oldest, r.fetchedAt);
          stale ||= r.stale;
          zona.push({ ...v, ...r.value });
        } catch {
          zona.push({ ...v, radius_km: null, rekomendasi: "", tanggal: null });
        }
      }
      return envelope({ value: { zona }, fetchedAt: oldest, stale });
    } catch (err) {
      app.log.warn({ message: err instanceof Error ? err.message : "unknown" }, "geofence gagal");
      return reply.code(503).send({ error: "Data belum tersedia saat ini" });
    }
  });
}
