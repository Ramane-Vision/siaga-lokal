/**
 * Proxy WMS publik MAGMA: semua request ke PVMBG lewat backend (juga menghindari CORS di web).
 * Hanya GetMap dan GetLegendGraphic untuk lapisan yang dipakai aplikasi. Query ke MAGMA disusun
 * ulang dari nilai yang sudah divalidasi, sehingga GetCapabilities dan lapisan lain tidak bisa lewat.
 */
import type { FastifyInstance } from "fastify";

const WMS_PATH = "/api/public/geohazard/map-layer/wms";
const LAYER =
  /^pmbgi:(KRB_GA_2023_KSP|ga_rek|krb_gempa_bumi_indonesia|krb_tsunami_indonesia|peta_potensi_tsunami_indonesia|zkgt_indonesia|prakiraan_20\d{2}_([1-9]|1[0-2]))$/;

export const TILE_TTL_MS = 3_600_000;
const MAX_ENTRIES = 600;
const MAX_UPSTREAM = 6;

interface Image {
  type: string;
  body: Buffer;
  at: number;
}

class UpstreamError extends Error {
  constructor(
    readonly status: number,
    readonly retryAfter?: string,
  ) {
    super(`WMS HTTP ${status}`);
  }
}

/** Menyusun ulang query yang sah; null bila permintaan ditolak. */
export function wmsQuery(raw: Record<string, unknown>): string | null {
  const q = new Map(Object.entries(raw).map(([k, v]) => [k.toLowerCase(), typeof v === "string" ? v : ""]));
  const request = q.get("request")?.toLowerCase();
  const out = new URLSearchParams({ service: "WMS", version: "1.1.1", format: "image/png" });

  if (request === "getlegendgraphic") {
    const layer = q.get("layer") ?? "";
    if (!LAYER.test(layer)) return null;
    out.set("request", "GetLegendGraphic");
    out.set("layer", layer);
    return out.toString();
  }
  if (request !== "getmap") return null;

  const layers = q.get("layers") ?? "";
  const bbox = (q.get("bbox") ?? "").split(",").map(Number);
  const size = [q.get("width"), q.get("height")].map(Number);
  if (!LAYER.test(layers)) return null;
  if ((q.get("srs") ?? q.get("crs")) !== "EPSG:3857") return null;
  if (bbox.length !== 4 || !bbox.every((n) => Number.isFinite(n) && Math.abs(n) <= 20_037_509)) return null;
  if (!size.every((n) => Number.isInteger(n) && n > 0 && n <= 512)) return null;

  out.set("request", "GetMap");
  out.set("layers", layers);
  out.set("styles", "");
  out.set("srs", "EPSG:3857");
  out.set("bbox", bbox.join(","));
  out.set("width", String(size[0]));
  out.set("height", String(size[1]));
  out.set("transparent", "true");
  return out.toString();
}

export function registerWmsRoutes(
  app: FastifyInstance,
  { baseUrl, fetcher = fetch, now = Date.now }: { baseUrl: string; fetcher?: typeof fetch; now?: () => number },
): void {
  const cache = new Map<string, Image>();
  const inflight = new Map<string, Promise<Image>>();
  const waiting: (() => void)[] = [];
  let active = 0;

  async function download(query: string): Promise<Image> {
    if (active >= MAX_UPSTREAM) await new Promise<void>((done) => waiting.push(done));
    else active++;
    try {
      const res = await fetcher(`${baseUrl.replace(/\/$/, "")}${WMS_PATH}?${query}`, { signal: AbortSignal.timeout(20_000) });
      const type = res.headers.get("content-type") ?? "";
      // Galat WMS bisa berstatus 200 dengan isi XML, jadi jenis isi ikut diperiksa.
      if (!res.ok || !type.startsWith("image/")) throw new UpstreamError(res.status, res.headers.get("retry-after") ?? undefined);
      const image = { type, body: Buffer.from(await res.arrayBuffer()), at: now() };
      cache.delete(query);
      cache.set(query, image);
      if (cache.size > MAX_ENTRIES) cache.delete(cache.keys().next().value!);
      return image;
    } finally {
      const next = waiting.shift();
      if (next) next();
      else active--;
    }
  }

  // Satu tampilan peta meminta banyak ubin sekaligus, jadi batasnya lebih longgar daripada rute lain.
  app.get("/api/wms", { config: { rateLimit: { max: 600, timeWindow: "1 minute" } } }, async (req, reply) => {
    const query = wmsQuery(req.query as Record<string, unknown>);
    if (!query) return reply.code(400).send({ error: "permintaan lapisan tidak dikenali" });

    let image = cache.get(query);
    if (!image || now() - image.at > TILE_TTL_MS) {
      let pending = inflight.get(query);
      if (!pending) {
        pending = download(query).finally(() => inflight.delete(query));
        inflight.set(query, pending);
      }
      try {
        image = await pending;
      } catch (err) {
        req.log.warn({ status: err instanceof UpstreamError ? err.status : undefined }, "WMS MAGMA gagal");
        if (err instanceof UpstreamError && err.status === 429) {
          return reply.code(429).header("retry-after", err.retryAfter ?? "60").send({ error: "lapisan sedang dibatasi" });
        }
        return reply.code(502).send({ error: "lapisan belum dapat dimuat" });
      }
    }
    return reply.header("cache-control", "public, max-age=3600").type(image.type).send(image.body);
  });
}
