import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { TILE_RATE_LIMIT } from "./rate_limit.js";

const MAGMA_WMS = "https://vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms";
const STATIC_LAYERS = new Set([
  "pmbgi:KRB_GA_2023_KSP",
  "pmbgi:ga_rek",
  "pmbgi:krb_gempa_bumi_indonesia",
  "pmbgi:krb_tsunami_indonesia",
  "pmbgi:peta_potensi_tsunami_indonesia",
  "pmbgi:zkgt_indonesia",
]);
const MAX_CACHE_ENTRIES = 800;
const MAX_CACHE_BYTES = 64 * 1024 * 1024;
// Satu layar lebar meminta puluhan ubin sekaligus; diantrekan supaya server MAGMA tidak dibanjiri.
const MAX_UPSTREAM = 4;
// Ubin MAGMA diambil ulang paling cepat sekali per jam per ubin (lapisan peta jarang berubah).
const CACHE_TTL_MS = 60 * 60_000;
const MAX_IMAGE_BYTES = 2 * 1024 * 1024;

type ImageEntry = { body: Buffer; contentType: string; expiresAt: number };
const imageCache = new Map<string, ImageEntry>();
const inFlight = new Map<string, Promise<ImageEntry>>();
let imageCacheBytes = 0;

function allowedLayer(layer: string): boolean {
  if (STATIC_LAYERS.has(layer)) return true;
  const match = /^pmbgi:prakiraan_(\d{4})_(\d{1,2})$/.exec(layer);
  if (!match) return false;
  const year = Number(match[1]);
  const month = Number(match[2]);
  if (month < 1 || month > 12) return false;
  const current = new Date();
  const currentMonth = current.getUTCFullYear() * 12 + current.getUTCMonth();
  const requestedMonth = year * 12 + month - 1;
  return Math.abs(requestedMonth - currentMonth) <= 1;
}

function remember(key: string, entry: ImageEntry): void {
  const old = imageCache.get(key);
  if (old) imageCacheBytes -= old.body.length;
  imageCache.delete(key);
  imageCache.set(key, entry);
  imageCacheBytes += entry.body.length;
  while (imageCache.size > MAX_CACHE_ENTRIES || imageCacheBytes > MAX_CACHE_BYTES) {
    const oldestKey = imageCache.keys().next().value as string | undefined;
    if (!oldestKey) break;
    const removed = imageCache.get(oldestKey)!;
    imageCacheBytes -= removed.body.length;
    imageCache.delete(oldestKey);
  }
}

let upstreamActive = 0;
const upstreamQueue: (() => void)[] = [];

async function withUpstreamSlot<T>(work: () => Promise<T>): Promise<T> {
  if (upstreamActive >= MAX_UPSTREAM) await new Promise<void>((resolve) => upstreamQueue.push(resolve));
  else upstreamActive++;
  try {
    return await work();
  } finally {
    const next = upstreamQueue.shift();
    if (next) next(); // slot diserahkan langsung ke antrean berikutnya
    else upstreamActive--;
  }
}

function isPng(body: Buffer): boolean {
  return body.length >= 8 && body.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
}

const querySchema = z.object({
  service: z.literal("WMS"),
  request: z.enum(["GetMap", "GetLegendGraphic"]),
  version: z.literal("1.1.1"),
  format: z.literal("image/png"),
  layers: z.string().optional(),
  layer: z.string().optional(),
  styles: z.string().optional(),
  srs: z.string().optional(),
  bbox: z.string().optional(),
  width: z.coerce.number().int().min(1).max(512).optional(),
  height: z.coerce.number().int().min(1).max(512).optional(),
  transparent: z.enum(["true", "false", "TRUE", "FALSE"]).optional(),
}).passthrough();

export function registerMapLayerRoutes(app: FastifyInstance, fetchImpl: typeof fetch = fetch): void {
  app.get("/api/map-layer/wms", { config: { rateLimit: TILE_RATE_LIMIT } }, async (req, reply) => {
    const parsed = querySchema.safeParse(req.query);
    if (!parsed.success) return reply.code(400).send({ error: "Parameter WMS tidak valid" });
    const q = parsed.data;
    const layer = q.request === "GetMap" ? q.layers : q.layer;
    if (!layer || !allowedLayer(layer) || (q.styles != null && q.styles !== "")) {
      return reply.code(400).send({ error: "Lapisan WMS tidak diizinkan" });
    }

    const upstream = new URL(MAGMA_WMS);
    upstream.searchParams.set("service", "WMS");
    upstream.searchParams.set("request", q.request);
    upstream.searchParams.set("version", q.version);
    upstream.searchParams.set("format", q.format);
    upstream.searchParams.set("styles", "");
    if (q.request === "GetMap") {
      if (q.srs !== "EPSG:3857" || !q.bbox || q.width == null || q.height == null || q.transparent !== "true") {
        return reply.code(400).send({ error: "Parameter ubin peta tidak valid" });
      }
      const coordinates = q.bbox.split(",").map(Number);
      const limit = 20_037_508.35;
      if (coordinates.length !== 4 || coordinates.some((n) => !Number.isFinite(n) || Math.abs(n) > limit) ||
          coordinates[0]! >= coordinates[2]! || coordinates[1]! >= coordinates[3]!) {
        return reply.code(400).send({ error: "Batas peta tidak valid" });
      }
      upstream.searchParams.set("layers", layer);
      upstream.searchParams.set("srs", q.srs);
      upstream.searchParams.set("bbox", coordinates.join(","));
      upstream.searchParams.set("width", String(q.width));
      upstream.searchParams.set("height", String(q.height));
      upstream.searchParams.set("transparent", "true");
    } else {
      upstream.searchParams.set("layer", layer);
    }

    const key = upstream.toString();
    const cached = imageCache.get(key);
    if (cached && cached.expiresAt > Date.now()) {
      imageCache.delete(key);
      imageCache.set(key, cached);
      return reply.type(cached.contentType).header("cache-control", "public, max-age=3600").send(cached.body);
    }
    if (cached) {
      imageCacheBytes -= cached.body.length;
      imageCache.delete(key);
    }

    let pending = inFlight.get(key);
    if (!pending) {
      pending = withUpstreamSlot(async () => {
        const response = await fetchImpl(key, {
          headers: { "user-agent": "SiagaLokal/1.0 (MAGMA WMS image proxy)" },
          signal: AbortSignal.timeout(12_000),
        });
        const contentType = response.headers.get("content-type")?.split(";")[0]?.trim().toLowerCase() ?? "";
        if (!response.ok || !contentType.startsWith("image/png")) {
          throw new Error(`MAGMA WMS returned HTTP ${response.status} (${contentType || "no content type"})`);
        }
        const body = Buffer.from(await response.arrayBuffer());
        if (body.length > MAX_IMAGE_BYTES || !isPng(body)) throw new Error("MAGMA WMS returned an invalid or oversized PNG");
        const entry = { body, contentType: "image/png", expiresAt: Date.now() + CACHE_TTL_MS };
        remember(key, entry);
        return entry;
      }).finally(() => inFlight.delete(key));
      inFlight.set(key, pending);
    }

    try {
      const image = await pending;
      return reply.type(image.contentType).header("cache-control", "public, max-age=3600").send(image.body);
    } catch (err) {
      app.log.warn({ err, layer, request: q.request }, "MAGMA WMS image request failed");
      return reply.code(502).header("cache-control", "no-store").send({ error: "Lapisan peta MAGMA belum tersedia" });
    }
  });
}
