import { readFileSync } from "node:fs";
import { describe, expect, it, vi } from "vitest";
import { fetchSafePoints, safePointsQuery, SafePointsUnavailable } from "./safepoints.js";

const sample = JSON.parse(
  readFileSync(new URL("../../docs/fixtures/safe-points.sample.json", import.meta.url), "utf8"),
);
const cfg = { SAFE_POINTS_URL: "http://safepoints:5080/", INTERNAL_KEY: "kunci-uji-1234567890", SAFE_POINTS_EXCLUDE: "volcano" };
const q = safePointsQuery.parse({ lat: -7.5, lng: 110.4 });

const jsonRes = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });

describe("safePointsQuery", () => {
  it("memakai default dan menolak di luar Indonesia", () => {
    expect(q.radius_m).toBe(3000);
    expect(q.limit).toBe(5);
    expect(safePointsQuery.safeParse({ lat: 40, lng: 110 }).success).toBe(false);
    expect(safePointsQuery.safeParse({ lat: -7, lng: 110, radius_m: 99999 }).success).toBe(false);
  });
});

describe("fetchSafePoints", () => {
  it("mengirim kunci internal dan parameter, lalu menerima contoh kontrak", async () => {
    const f = vi.fn().mockResolvedValue(jsonRes(sample));
    const r = await fetchSafePoints(cfg, q, f as unknown as typeof fetch);
    expect(r.points).toHaveLength(2);
    const [url, init] = f.mock.calls[0] as [URL, RequestInit];
    expect(url.pathname).toBe("/safe-points");
    expect(url.searchParams.get("exclude")).toBe("volcano");
    expect((init.headers as Record<string, string>)["x-internal-key"]).toBe(cfg.INTERNAL_KEY);
  });

  it("meneruskan route.profile dari layanan (zod tidak boleh membuangnya) dan tetap menerima respons tanpa profile", async () => {
    const body = structuredClone(sample);
    body.points[0].route.profile = "foot";
    const r = await fetchSafePoints(cfg, q, vi.fn().mockResolvedValue(jsonRes(body)) as unknown as typeof fetch);
    expect(r.points[0]?.route?.profile).toBe("foot");
    const lama = await fetchSafePoints(cfg, q, vi.fn().mockResolvedValue(jsonRes(sample)) as unknown as typeof fetch);
    expect(lama.points[0]?.route?.profile).toBeUndefined();
  });

  it("meneruskan fetched_at dan stale agar umur data titik dapat ditampilkan", async () => {
    const body = { ...structuredClone(sample), fetched_at: "2026-12-11T10:00:00Z", stale: true };
    const r = await fetchSafePoints(cfg, q, vi.fn().mockResolvedValue(jsonRes(body)) as unknown as typeof fetch);
    expect(r.fetched_at).toBe("2026-12-11T10:00:00Z");
    expect(r.stale).toBe(true);
  });

  it("gagal jelas bila SAFE_POINTS_URL belum diatur", async () => {
    await expect(fetchSafePoints({ ...cfg, SAFE_POINTS_URL: undefined }, q)).rejects.toBeInstanceOf(SafePointsUnavailable);
  });

  it("menolak respons yang menyimpang dari kontrak", async () => {
    const f = vi.fn().mockResolvedValue(jsonRes({ points: "bukan array" }));
    await expect(fetchSafePoints(cfg, q, f as unknown as typeof fetch)).rejects.toBeInstanceOf(SafePointsUnavailable);
  });

  it("menganggap galat jaringan dan HTTP non-200 sebagai tidak tersedia", async () => {
    const net = vi.fn().mockRejectedValue(new Error("ECONNREFUSED"));
    await expect(fetchSafePoints(cfg, q, net as unknown as typeof fetch)).rejects.toBeInstanceOf(SafePointsUnavailable);
    const bad = vi.fn().mockResolvedValue(jsonRes({ error: "x" }, 502));
    await expect(fetchSafePoints(cfg, q, bad as unknown as typeof fetch)).rejects.toBeInstanceOf(SafePointsUnavailable);
  });
});
