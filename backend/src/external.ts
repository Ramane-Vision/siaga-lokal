/**
 * Sumber pelengkap di luar MAGMA: gempa BMKG dan prakiraan cuaca Open-Meteo.
 * Masing-masing bisa dimatikan lewat ENABLE_BMKG=false atau ENABLE_OPENMETEO=false.
 * Nilai diteruskan apa adanya, tanpa tafsiran atau skor buatan sendiri.
 */
import type { FastifyInstance, FastifyReply } from "fastify";
import { z } from "zod";
import type { Fetched, TtlCache } from "./cache.js";
import { envelope } from "./meta.js";

export const BMKG_SOURCE = "BMKG (Badan Meteorologi, Klimatologi, dan Geofisika)";
export const OPENMETEO_SOURCE = "Open-Meteo.com (CC BY 4.0). Prakiraan model, bukan BMKG";

const BMKG_BASE = "https://data.bmkg.go.id/DataMKG/TEWS";
const OPENMETEO_URL = "https://api.open-meteo.com/v1/forecast";

const locationQuery = z.object({
  lat: z.coerce.number().min(-11.5).max(6.5),
  lng: z.coerce.number().min(94.5).max(141.5),
});

type Obj = Record<string, unknown>;
const obj = (v: unknown): Obj => (v && typeof v === "object" ? (v as Obj) : {});
const str = (v: unknown): string | null => (typeof v === "string" && v.trim() ? v.trim() : null);
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const arr = (v: unknown): unknown[] => (Array.isArray(v) ? v : []);

export function projectQuake(raw: unknown) {
  const g = obj(raw);
  const coordinates = str(g.Coordinates)?.split(",").map((part) => Number(part.trim()));
  const lat = coordinates?.length === 2 && Number.isFinite(coordinates[0]) && Math.abs(coordinates[0]!) <= 90 ? coordinates[0]! : null;
  const lng = coordinates?.length === 2 && Number.isFinite(coordinates[1]) && Math.abs(coordinates[1]!) <= 180 ? coordinates[1]! : null;
  return {
    waktu: str(g.DateTime),
    tanggal: str(g.Tanggal),
    jam: str(g.Jam),
    lat,
    lng,
    magnitude: str(g.Magnitude),
    kedalaman: str(g.Kedalaman),
    wilayah: str(g.Wilayah),
    potensi: str(g.Potensi),
    dirasakan: str(g.Dirasakan),
  };
}

export function projectBmkg(latest: unknown, significant: unknown, felt: unknown) {
  const gempa = (body: unknown) => obj(obj(body).Infogempa).gempa;
  const first = projectQuake(gempa(latest));
  const list = arr(gempa(significant)).slice(0, 15).map(projectQuake);
  const feltList = arr(gempa(felt)).slice(0, 15).map(projectQuake);
  if (!first.wilayah && list.length === 0 && feltList.length === 0) throw new Error("Respons BMKG kosong");
  return { terbaru: first.wilayah ? first : null, signifikan: list, dirasakan: feltList };
}

/** Ambil titik waktu tiap 3 jam, maksimal 8 (24 jam ke depan), mulai dari jam sekarang. */
export function projectWeather(body: unknown, now: number) {
  const b = obj(body);
  const h = obj(b.hourly);
  const offset = num(b.utc_offset_seconds) ?? 0;
  const points = arr(h.time)
    .map((t, i) => ({ t: str(t), i }))
    .filter(({ t }) => t !== null && Date.parse(`${t}Z`) - offset * 1000 > now - 3600_000)
    .filter((_, n) => n % 3 === 0)
    .slice(0, 8)
    .map(({ t, i }) => ({
      waktu_lokal: t,
      hujan_mm: num(arr(h.precipitation)[i]),
      peluang_hujan_persen: num(arr(h.precipitation_probability)[i]),
      angin_kmh: num(arr(h.wind_speed_10m)[i]),
      arah_angin_derajat: num(arr(h.wind_direction_10m)[i]),
      kode_cuaca: num(arr(h.weather_code)[i]),
      siang: num(arr(h.is_day)[i]) === null ? null : num(arr(h.is_day)[i]) === 1,
    }));
  if (points.length === 0) throw new Error("Respons Open-Meteo kosong");
  return { zona_waktu: str(b.timezone_abbreviation), jam: points };
}

export function registerExternalRoutes(
  app: FastifyInstance,
  deps: { cache: TtlCache; fetcher?: typeof fetch; env?: NodeJS.ProcessEnv; now?: () => number },
): void {
  const { cache, fetcher = fetch, env = process.env, now = Date.now } = deps;

  async function getJson(url: string): Promise<unknown> {
    const res = await fetcher(url, { signal: AbortSignal.timeout(10_000) });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return res.json();
  }

  async function answer<T>(reply: FastifyReply, source: string, load: () => Promise<Fetched<T>>) {
    try {
      return envelope(await load(), source);
    } catch (err) {
      app.log.warn({ source, message: err instanceof Error ? err.message : "unknown" }, "sumber luar gagal");
      return reply.code(503).send({ error: "Data belum tersedia saat ini" });
    }
  }

  if (env.ENABLE_BMKG !== "false") {
    app.get("/api/bmkg/quakes", (_req, reply) =>
      answer(reply, BMKG_SOURCE, () =>
        cache.get("bmkg:quakes", 120_000, async () => {
          const results = await Promise.allSettled([
            getJson(`${BMKG_BASE}/autogempa.json`),
            getJson(`${BMKG_BASE}/gempaterkini.json`),
            getJson(`${BMKG_BASE}/gempadirasakan.json`),
          ]);
          const [latest, significant, felt] = results.map((r) => r.status === "fulfilled" ? r.value : {});
          return projectBmkg(latest, significant, felt);
        }),
      ),
    );
  }

  if (env.ENABLE_OPENMETEO !== "false") {
    app.get("/api/weather", (req, reply) => {
      const q = locationQuery.safeParse(req.query);
      if (!q.success) return reply.code(400).send({ error: "lat/lng tidak valid (wilayah Indonesia)" });
      // Pembulatan ~1 km: cukup untuk model cuaca, dan lokasi persis pengguna tidak dikirim ke luar.
      const lat = q.data.lat.toFixed(2);
      const lng = q.data.lng.toFixed(2);
      const url =
        `${OPENMETEO_URL}?latitude=${lat}&longitude=${lng}&forecast_days=2&timezone=auto` +
        "&hourly=precipitation,precipitation_probability,wind_speed_10m,wind_direction_10m,weather_code,is_day";
      return answer(reply, OPENMETEO_SOURCE, () =>
        cache.get(`weather:${lat},${lng}`, 1800_000, async () => projectWeather(await getJson(url), now())),
      );
    });
  }
}
