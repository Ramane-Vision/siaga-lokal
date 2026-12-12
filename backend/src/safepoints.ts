import { z } from "zod";
import type { Config } from "./config.js";

const zoneType = z.enum(["volcano", "ground_movement", "earthquake", "tsunami"]);

export const safePointsSchema = z.object({
  origin: z.object({ lat: z.number(), lng: z.number() }),
  points: z
    .array(
      z.object({
        id: z.string(),
        name: z.string().nullable().optional(),
        kind: z.string(),
        lat: z.number(),
        lng: z.number(),
        distance_m: z.number(),
        zones: z.array(
          z.object({ type: zoneType, label: z.string().optional(), level: z.string().optional() }),
        ),
        route: z
          .object({
            distance_m: z.number(),
            duration_s: z.number(),
            geometry: z.array(z.tuple([z.number(), z.number()])),
            // "foot" = layanan menyatakan durasi adalah waktu jalan kaki; "unverified" atau kosong = jangan tulis "jalan kaki".
            profile: z.string().optional(),
          })
          .nullable()
          .optional(),
      }),
    )
    .max(10),
  attribution: z.array(z.string()),
  generated_at: z.string(),
  // Umur data titik: kapan daftar terakhir diambil dari OSM, dan apakah disajikan dari simpanan lama karena Overpass gagal.
  fetched_at: z.string().optional(),
  stale: z.boolean().optional(),
});

export type SafePoints = z.infer<typeof safePointsSchema>;

export const safePointsQuery = z.object({
  lat: z.coerce.number().min(-11.5).max(6.5),
  lng: z.coerce.number().min(94.5).max(141.5),
  radius_m: z.coerce.number().int().min(200).max(5000).default(3000),
  limit: z.coerce.number().int().min(1).max(10).default(5),
});
export type SafePointsQuery = z.infer<typeof safePointsQuery>;

export class SafePointsUnavailable extends Error {
  constructor(message = "Layanan titik aman tidak tersedia") {
    super(message);
  }
}

/**
 * Meneruskan permintaan ke layanan titik aman (C#). Respons divalidasi terhadap skema
 * sebelum diteruskan ke klien, sehingga data yang menyimpang ditolak, bukan ditampilkan.
 */
export async function fetchSafePoints(
  cfg: Pick<Config, "SAFE_POINTS_URL" | "INTERNAL_KEY" | "SAFE_POINTS_EXCLUDE">,
  q: SafePointsQuery,
  doFetch: typeof fetch = fetch,
): Promise<SafePoints> {
  if (!cfg.SAFE_POINTS_URL) throw new SafePointsUnavailable("SAFE_POINTS_URL belum diatur");

  const url = new URL(`${cfg.SAFE_POINTS_URL.replace(/\/$/, "")}/safe-points`);
  url.searchParams.set("lat", String(q.lat));
  url.searchParams.set("lng", String(q.lng));
  url.searchParams.set("radius_m", String(q.radius_m));
  url.searchParams.set("limit", String(q.limit));
  if (cfg.SAFE_POINTS_EXCLUDE) url.searchParams.set("exclude", cfg.SAFE_POINTS_EXCLUDE);

  let res: Response;
  try {
    res = await doFetch(url, {
      headers: { accept: "application/json", ...(cfg.INTERNAL_KEY ? { "x-internal-key": cfg.INTERNAL_KEY } : {}) },
      signal: AbortSignal.timeout(25_000),
    });
  } catch {
    throw new SafePointsUnavailable();
  }
  if (!res.ok) throw new SafePointsUnavailable(`Layanan titik aman menjawab ${res.status}`);

  const parsed = safePointsSchema.safeParse(await res.json().catch(() => null));
  if (!parsed.success) throw new SafePointsUnavailable("Respons layanan titik aman tidak sesuai kontrak");
  return parsed.data;
}
