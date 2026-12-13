import type { FastifyInstance } from "fastify";
import { z } from "zod";
import type { TtlCache } from "../cache.js";
import type { Config } from "../config.js";
import {
  projectActivityReport,
  projectEarthquake,
  projectEruption,
  projectGroundMovement,
  projectVona,
  volcanoCode,
} from "../latest.js";
import { envelope, SAFE_POINTS_SOURCE } from "../meta.js";
import { allowedPhotoUrl, fetchPhoto } from "../photo.js";
import { fetchSafePoints, safePointsQuery, SafePointsUnavailable } from "../safepoints.js";
import { MagmaAuthError } from "../magma/auth.js";
import { MagmaHttpError, type MagmaClient } from "../magma/client.js";

const locationQuery = z.object({
  lat: z.coerce.number().min(-11.5).max(6.5),
  lng: z.coerce.number().min(94.5).max(141.5),
});

export function registerApiRoutes(
  app: FastifyInstance,
  deps: { cfg: Config; cache: TtlCache; magma: MagmaClient },
): void {
  const { cfg, cache, magma } = deps;
  const sec = (n: number) => n * 1000;

  app.get("/api/health", async () => ({ ok: true }));

  // Bahaya di titik pengguna (publik di MAGMA, tetap lewat backend agar ter-cache).
  app.get("/api/risk", async (req, reply) => {
    const q = locationQuery.safeParse(req.query);
    if (!q.success) return reply.code(400).send({ error: "lat/lng tidak valid (wilayah Indonesia)" });
    // Pembulatan ~110 m agar permintaan berdekatan berbagi cache.
    const lat = q.data.lat.toFixed(3);
    const lng = q.data.lng.toFixed(3);
    const r = await cache.get(`risk:${lat},${lng}`, sec(cfg.CACHE_TTL_LOCATION), () =>
      magma.getJson<unknown>(`/api/public/geohazard/my-location?lat=${lat}&lng=${lng}`, { auth: false }),
    );
    return envelope(r);
  });

  // Titik kumpul terdekat + rute. Dilayani layanan C# terpisah; Node hanya memvalidasi dan menyimpan cache.
  app.get("/api/safe-points", async (req, reply) => {
    const q = safePointsQuery.safeParse(req.query);
    if (!q.success) return reply.code(400).send({ error: "Parameter tidak valid" });
    const key = `safe:${q.data.lat.toFixed(3)},${q.data.lng.toFixed(3)},${q.data.radius_m},${q.data.limit}`;
    const r = await cache.get(key, sec(cfg.CACHE_TTL_SAFEPOINTS), () => fetchSafePoints(cfg, q.data));
    return envelope(r, SAFE_POINTS_SOURCE);
  });

  app.get("/api/volcano/status", async () => {
    const r = await cache.get("volcano:status-date", sec(cfg.CACHE_TTL_STATUS), () =>
      magma.getJson<unknown>("/api/v2/volcano/list/status-date"),
    );
    return envelope(r);
  });

  // Laporan aktivitas terbaru satu gunung. Nama dicocokkan dengan daftar resmi, lalu kodenya dipakai.
  app.get("/api/volcano/report", async (req, reply) => {
    const q = z.object({ nama: z.string().min(2).max(40).regex(/^[A-Za-z .'-]+$/) }).safeParse(req.query);
    if (!q.success) return reply.code(400).send({ error: "Nama gunung tidak valid" });
    const list = await cache.get("volcano:list", sec(86_400), () => magma.getJson<unknown>("/api/v2/volcano/list"));
    const code = volcanoCode(list.value, q.data.nama);
    if (!code) return reply.code(404).send({ error: "Gunung tidak ditemukan" });
    const r = await cache.get(`report:${code}`, sec(3600), async () =>
      projectActivityReport(await magma.getJson<unknown>(`/api/v2/volcano/var/${code}`)),
    );
    return envelope(r);
  });

  // Kejadian terkini. Tiap sumber di-cache terpisah; kegagalan satu sumber tidak menjatuhkan yang lain.
  app.get("/api/latest", async () => {
    // Yang disimpan di cache adalah hasil proyeksi (kecil), bukan laporan HTML mentah.
    const sources = {
      earthquake: { path: "/api/v2/earthquake-tsunami/latest", project: projectEarthquake },
      ground_movement: { path: "/api/v2/ground-movement/latest", project: projectGroundMovement },
      vona: { path: "/api/v2/volcano/vona/latest", project: projectVona },
      eruption: { path: "/api/v2/volcano/ven/latest", project: projectEruption },
    } as const;

    const entries = await Promise.all(
      Object.entries(sources).map(async ([key, src]) => {
        try {
          const r = await cache.get(`latest:${key}`, sec(cfg.CACHE_TTL_LATEST), async () =>
            src.project(await magma.getJson<unknown>(src.path)),
          );
          return [key, envelope(r)] as const;
        } catch {
          return [key, null] as const;
        }
      }),
    );
    return Object.fromEntries(entries);
  });

  // Foto letusan terbaru, diteruskan dari MAGMA. Tanpa parameter dari klien (parameter ?v hanya pemecah cache).
  app.get("/api/photo/eruption", async (_req, reply) => {
    const latest = await cache.get("latest:eruption", sec(cfg.CACHE_TTL_LATEST), async () =>
      projectEruption(await magma.getJson<unknown>("/api/v2/volcano/ven/latest")),
    );
    const url = allowedPhotoUrl(latest.value.foto);
    if (!url) return reply.code(404).send({ error: "Foto tidak tersedia" });
    const photo = await cache.get(`photo:${url.href}`, sec(86_400), () => fetchPhoto(url));
    return reply.type(photo.value.type).header("cache-control", "public, max-age=300").send(photo.value.body);
  });

  app.setErrorHandler((err, _req, reply) => {
    if (err instanceof MagmaAuthError) {
      if (err.retryAfterSec) reply.header("retry-after", String(err.retryAfterSec));
      return reply.code(503).send({ error: "Autentikasi ke MAGMA belum tersedia, coba lagi nanti" });
    }
    if (err instanceof SafePointsUnavailable) {
      return reply.code(503).send({ error: "Data titik kumpul belum tersedia saat ini" });
    }
    if (err instanceof MagmaHttpError) {
      if (err.retryAfterSec) reply.header("retry-after", String(err.retryAfterSec));
      return reply.code(err.status === 429 ? 429 : 502).send({ error: "Layanan MAGMA tidak tersedia" });
    }
    // Batas laju: tanpa ini penolakan 429 terkirim sebagai 500 dan tercatat sebagai galat server.
    if ((err as { statusCode?: number }).statusCode === 429) {
      return reply.code(429).send({ error: "Terlalu banyak permintaan, coba lagi sebentar" });
    }
    // Pesan galat internal tidak dikirim ke klien.
    const e = err instanceof Error ? err : new Error("unknown");
    app.log.error({ err: { name: e.name, message: e.message } }, "unhandled");
    return reply.code(500).send({ error: "Terjadi kesalahan pada server" });
  });
}
