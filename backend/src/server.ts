import path from "node:path";
import cors from "@fastify/cors";
import rateLimit from "@fastify/rate-limit";
import Fastify from "fastify";
import { TtlCache } from "./cache.js";

import { loadConfig } from "./config.js";
import { registerExternalRoutes } from "./external.js";
import { registerGeofenceRoutes } from "./geofence.js";
import { registerInariskTileRoutes } from "./inarisk_tile.js";
import { registerMapLayerRoutes } from "./map_layer.js";
import { TokenManager } from "./magma/auth.js";
import { MagmaClient } from "./magma/client.js";
import { registerApiRoutes } from "./routes/api.js";

async function main(): Promise<void> {
  const cfg = loadConfig();
  const app = Fastify({
    // Di belakang Caddy (port backend tidak dipublikasikan): ambil IP klien asli dari X-Forwarded-For agar batas laju per pengguna.
    trustProxy: true,
    logger: {
      level: "info",
      // Pastikan header otorisasi tidak pernah tercatat.
      redact: ["req.headers.authorization", "req.headers.cookie"],
      serializers: {
        // Buang query string dari log: berisi koordinat pengguna (lat/lng) yang tidak perlu disimpan.
        req(req: { method?: string; url?: string; hostname?: string; ip?: string }) {
          return { method: req.method, url: (req.url ?? "").split("?")[0], hostname: req.hostname, remoteAddress: req.ip };
        },
      },
    },
  });

  await app.register(cors, { origin: cfg.CORS_ORIGINS.split(",").map((s) => s.trim()) });
  await app.register(rateLimit, {
    max: 120,
    timeWindow: "1 minute",
    // Layanan titik aman (C#) memanggil /api/risk beberapa kali per permintaan; lewati batas bila kunci internal cocok.
    allowList: (req) => Boolean(cfg.INTERNAL_KEY) && req.headers["x-internal-key"] === cfg.INTERNAL_KEY,
  });

  const tokens = new TokenManager(cfg);
  const magma = new MagmaClient(cfg, tokens);
  const cache = new TtlCache(cfg.STALE_AFTER * 1000);

  registerApiRoutes(app, { cfg, cache, magma });
  registerExternalRoutes(app, { cache });
  registerGeofenceRoutes(app, { cache, magma });
  registerMapLayerRoutes(app, fetch, { cacheDir: path.join(process.cwd(), ".cache", "magma-tiles") });
  registerInariskTileRoutes(app);

  await app.listen({ port: cfg.PORT, host: cfg.HOST });
}

main().catch((err: unknown) => {
  console.error(err instanceof Error ? err.message : "Gagal memulai server");
  process.exit(1);
});
