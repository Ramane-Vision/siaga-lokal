import { describe, expect, it, vi } from "vitest";
import { TtlCache } from "./cache.js";

describe("TtlCache", () => {
  it("tidak memanggil loader dua kali selama TTL", async () => {
    let t = 0;
    const cache = new TtlCache(1_800_000, () => t);
    const loader = vi.fn().mockResolvedValue("a");
    await cache.get("k", 5000, loader);
    t = 2000;
    const r = await cache.get("k", 5000, loader);
    expect(loader).toHaveBeenCalledTimes(1);
    expect(r.stale).toBe(false);
  });

  it("menggabungkan request bersamaan menjadi satu panggilan", async () => {
    const cache = new TtlCache(1_800_000);
    const loader = vi.fn().mockImplementation(() => new Promise((r) => setTimeout(() => r("x"), 20)));
    await Promise.all([cache.get("k", 1000, loader), cache.get("k", 1000, loader)]);
    expect(loader).toHaveBeenCalledTimes(1);
  });

  it("mengembalikan data lama bertanda stale saat upstream gagal", async () => {
    let t = 0;
    const cache = new TtlCache(1_800_000, () => t);
    await cache.get("k", 1000, async () => "lama");
    t = 5000;
    const r = await cache.get("k", 1000, async () => {
      throw new Error("down");
    });
    expect(r.value).toBe("lama");
    expect(r.stale).toBe(true);
  });

  it("menandai data stale bila lebih tua dari ambang meski upstream sehat", async () => {
    let t = 0;
    const cache = new TtlCache(60_000, () => t);
    await cache.get("k", 10_000_000, async () => "v");
    t = 120_000;
    const r = await cache.get("k", 10_000_000, async () => "baru");
    expect(r.value).toBe("v");
    expect(r.stale).toBe(true);
  });

  it("melempar galat bila tidak ada data tersimpan", async () => {
    const cache = new TtlCache(60_000);
    await expect(
      cache.get("k", 1000, async () => {
        throw new Error("down");
      }),
    ).rejects.toThrow("down");
  });
});
