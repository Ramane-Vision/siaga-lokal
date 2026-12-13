import { mkdir, readFile, rename, stat, writeFile } from "node:fs/promises";
import path from "node:path";
import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { TILE_RATE_LIMIT } from "./rate_limit.js";

// Layanan BNPB lambat dan kadang tidak menjawab. Ubin disimpan di memori dan di disk agar tetap tersedia
// saat BNPB macet. Data indeks bahaya jarang berubah, jadi ubin dianggap segar 24 jam dan dipakai
// sebagai cadangan tanpa batas umur bila BNPB gagal menjawab.
const BNPB_HOST = "https://gis.bnpb.go.id/server/rest/services/inarisk";

type Source = { service: string; imageServer: boolean };
const SOURCES: Record<string, Source> = {
  INDEKS_BAHAYA_GUNUNGAPI: { service: "layer_bahaya_letusan_gunungapi", imageServer: false },
  INDEKS_BAHAYA_GEMPABUMI: { service: "layer_bahaya_gempabumi", imageServer: true },
  INDEKS_BAHAYA_TSUNAMI: { service: "layer_bahaya_tsunami_30", imageServer: false },
  INDEKS_BAHAYA_TANAHLONGSOR: { service: "layer_bahaya_tanah_longsor_30", imageServer: false },
};

const MAX_MEMORY_ENTRIES = 400;
const MAX_MEMORY_BYTES = 48 * 1024 * 1024;
const FRESH_MS = 24 * 3600_000;
const FAIL_BACKOFF_MS = 30_000;
const MAX_IMAGE_BYTES = 2 * 1024 * 1024;
const MAX_CONCURRENT = 4;
const UPSTREAM_TIMEOUT_MS = 25_000;
const WORLD = 20037508.342789244;

type Entry = { body: Buffer; storedAt: number };

function isPng(body: Buffer): boolean {
  return body.length >= 8 && body.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
}

export function inariskUpstreamUrl(layer: string, z: number, x: number, y: number): string {
  const src = SOURCES[layer]!;
  const span = (WORLD * 2) / 2 ** z;
  const west = -WORLD + x * span;
  const north = WORLD - y * span;
  const u = new URL(`${BNPB_HOST}/${src.service}/${src.imageServer ? "ImageServer/exportImage" : "MapServer/export"}`);
  u.searchParams.set("bbox", [west, north - span, west + span, north].map((n) => n.toFixed(3)).join(","));
  u.searchParams.set("bboxSR", "3857");
  u.searchParams.set("imageSR", "3857");
  u.searchParams.set("size", "256,256");
  u.searchParams.set("format", "png32");
  u.searchParams.set("transparent", "true");
  u.searchParams.set("f", "image");
  if (src.imageServer) u.searchParams.set("renderingRule", JSON.stringify({ rasterFunction: src.service }));
  return u.toString();
}

const querySchema = z.object({
  layer: z.string().refine((l) => Object.hasOwn(SOURCES, l)),
  z: z.coerce.number().int().min(0).max(19),
  x: z.coerce.number().int().min(0),
  y: z.coerce.number().int().min(0),
});

export function registerInariskTileRoutes(
  app: FastifyInstance,
  opts: { fetchImpl?: typeof fetch; cacheDir?: string; now?: () => number } = {},
): void {
  const fetchImpl = opts.fetchImpl ?? fetch;
  const cacheDir = opts.cacheDir ?? path.join(process.cwd(), ".cache", "inarisk-tiles");
  const now = opts.now ?? Date.now;

  const memory = new Map<string, Entry>();
  let memoryBytes = 0;
  const inFlight = new Map<string, Promise<Buffer>>();
  const failedAt = new Map<string, number>();
  let running = 0;
  const waiters: Array<() => void> = [];

  async function acquire(): Promise<void> {
    if (running < MAX_CONCURRENT) {
      running++;
      return;
    }
    await new Promise<void>((resolve) => waiters.push(resolve));
  }
  function release(): void {
    const next = waiters.shift();
    if (next) next();
    else running--;
  }

  function remember(key: string, entry: Entry): void {
    const old = memory.get(key);
    if (old) memoryBytes -= old.body.length;
    memory.delete(key);
    memory.set(key, entry);
    memoryBytes += entry.body.length;
    while (memory.size > MAX_MEMORY_ENTRIES || memoryBytes > MAX_MEMORY_BYTES) {
      const oldest = memory.keys().next().value as string | undefined;
      if (!oldest) break;
      memoryBytes -= memory.get(oldest)!.body.length;
      memory.delete(oldest);
    }
  }


  async function readDisk(file: string): Promise<Entry | null> {
    try {
      const [body, st] = await Promise.all([readFile(file), stat(file)]);
      return isPng(body) ? { body, storedAt: st.mtimeMs } : null;
    } catch {
      return null;
    }
  }

  async function writeDisk(file: string, body: Buffer): Promise<void> {
    try {
      await mkdir(cacheDir, { recursive: true });
      const tmp = `${file}.${process.pid}.tmp`;
      await writeFile(tmp, body);
      await rename(tmp, file);
    } catch (err) {
      app.log.warn({ err }, "Gagal menyimpan ubin InaRISK ke disk");
    }
  }

  app.get("/api/inarisk/tile", { config: { rateLimit: TILE_RATE_LIMIT } }, async (req, reply) => {
    const parsed = querySchema.safeParse(req.query);
    if (!parsed.success) return reply.code(400).send({ error: "Parameter ubin tidak valid" });
    const { layer, z: zoom, x, y } = parsed.data;
    if (x >= 2 ** zoom || y >= 2 ** zoom) return reply.code(400).send({ error: "Koordinat ubin di luar jangkauan" });

    const key = `${layer}_${zoom}_${x}_${y}`;
    const file = path.join(cacheDir, path.basename(`${key}.png`));
    const send = (body: Buffer, state: "hit" | "miss" | "stale") =>
      reply
        .type("image/png")
        .header("x-cache", state)
        .header("cache-control", state === "stale" ? "public, max-age=60" : "public, max-age=3600")
        .send(body);

    let candidate = memory.get(key) ?? null;
    if (candidate) {
      memory.delete(key);
      memory.set(key, candidate);
    } else {
      candidate = await readDisk(file);
      if (candidate) remember(key, candidate);
    }
    if (candidate && now() - candidate.storedAt < FRESH_MS) return send(candidate.body, "hit");

    const lastFail = failedAt.get(key);
    if (lastFail && now() - lastFail < FAIL_BACKOFF_MS) {
      if (candidate) return send(candidate.body, "stale");
      return reply.code(502).header("cache-control", "no-store").send({ error: "Lapisan InaRISK belum tersedia" });
    }

    let pending = inFlight.get(key);
    if (!pending) {
      pending = (async () => {
        await acquire();
        try {
          const response = await fetchImpl(inariskUpstreamUrl(layer, zoom, x, y), {
            headers: { "user-agent": "SiagaLokal/1.0 (InaRISK tile cache)" },
            signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS),
          });
          const type = response.headers.get("content-type")?.split(";")[0]?.trim().toLowerCase() ?? "";
          if (!response.ok || type !== "image/png") throw new Error(`BNPB HTTP ${response.status} (${type || "tanpa tipe"})`);
          const body = Buffer.from(await response.arrayBuffer());
          if (body.length > MAX_IMAGE_BYTES || !isPng(body)) throw new Error("BNPB mengembalikan PNG tidak valid atau terlalu besar");
          remember(key, { body, storedAt: now() });
          failedAt.delete(key);
          await writeDisk(file, body);
          return body;
        } finally {
          release();
        }
      })().finally(() => inFlight.delete(key));
      inFlight.set(key, pending);
    }

    try {
      return send(await pending, "miss");
    } catch (err) {
      failedAt.set(key, now());
      app.log.warn({ err }, "Ubin InaRISK dari BNPB gagal");
      if (candidate) return send(candidate.body, "stale");
      return reply.code(502).header("cache-control", "no-store").send({ error: "Lapisan InaRISK belum tersedia" });
    }
  });
}
