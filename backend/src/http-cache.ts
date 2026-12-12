import { createHash } from "node:crypto";
import type { FastifyInstance } from "fastify";

/**
 * Cache-Control + ETag untuk respons yang mahal dihitung dan jarang berubah, agar klien dapat revalidasi murah
 * (If-None-Match -> 304 tanpa badan) dan tetap dapat memakai salinan lama bila jaringan buruk.
 *
 * "private": URL memuat koordinat pengguna, jadi cache bersama (proxy/CDN) tidak boleh menyimpannya.
 */
export const CACHE_CONTROL = "private, max-age=60, stale-while-revalidate=300, stale-if-error=86400";
const PATHS = new Set(["/api/risk", "/api/safe-points"]);

export function etagOf(payload: string | Buffer): string {
  return `"${createHash("sha1").update(payload).digest("base64url")}"`;
}

/** Benar bila salah satu etag dalam header If-None-Match cocok (perbandingan lemah, sesuai RFC 9110 bagian 13.1.2). */
export function matchesIfNoneMatch(header: string | undefined, etag: string): boolean {
  if (!header) return false;
  if (header.trim() === "*") return true;
  const strip = (v: string) => v.trim().replace(/^W\//, "");
  return header.split(",").some((v) => strip(v) === etag);
}

export function registerHttpCache(app: FastifyInstance): void {
  app.addHook("onSend", async (req, reply, payload) => {
    if (req.method !== "GET" || reply.statusCode !== 200) return payload;
    if (!PATHS.has(req.url.split("?")[0] ?? "")) return payload;
    if (typeof payload !== "string" && !Buffer.isBuffer(payload)) return payload;

    const etag = etagOf(payload);
    void reply.header("ETag", etag).header("Cache-Control", CACHE_CONTROL);
    if (matchesIfNoneMatch(req.headers["if-none-match"], etag)) {
      void reply.code(304).removeHeader("content-length");
      return "";
    }
    return payload;
  });
}
