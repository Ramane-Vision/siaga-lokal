import { mkdtemp, readFile, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { describe, expect, it, vi } from "vitest";
import { MagmaAuthError, TokenManager } from "./auth.js";

const base = { MAGMA_APP_ID: "app-uji", MAGMA_SECRET_KEY: "rahasia-uji", MAGMA_BASE_URL: "https://magma.invalid/data" };
const loginOk = (token: string) =>
  vi.fn().mockResolvedValue(new Response(JSON.stringify({ token }), { status: 200 }));

async function tmpFile() {
  const dir = await mkdtemp(path.join(tmpdir(), "siaga-tok-"));
  return path.join(dir, "token.json");
}

describe("TokenManager", () => {
  it("login sekali lalu memakai ulang token", async () => {
    const f = loginOk("token-hasil-login-123456");
    const tm = new TokenManager(base, await tmpFile(), Date.now, f as unknown as typeof fetch);
    expect(await tm.getToken()).toBe("token-hasil-login-123456");
    expect(await tm.getToken()).toBe("token-hasil-login-123456");
    expect(f).toHaveBeenCalledTimes(1);
  });

  it("memakai MAGMA_TOKEN dari env tanpa login", async () => {
    const f = loginOk("tidak-dipakai-xxxxxxxxxxxx");
    const tm = new TokenManager(
      { ...base, MAGMA_TOKEN: "token-dari-env-1234567890" },
      await tmpFile(),
      Date.now,
      f as unknown as typeof fetch,
    );
    expect(await tm.getToken()).toBe("token-dari-env-1234567890");
    expect(f).not.toHaveBeenCalled();
  });

  it("token di disk didahulukan atas token env", async () => {
    const file = await tmpFile();
    await writeFile(file, JSON.stringify({ token: "token-dari-disk-123456789", loginAt: Date.now() }));
    const f = loginOk("x");
    const tm = new TokenManager(
      { ...base, MAGMA_TOKEN: "token-dari-env-1234567890" },
      file,
      Date.now,
      f as unknown as typeof fetch,
    );
    expect(await tm.getToken()).toBe("token-dari-disk-123456789");
    expect(f).not.toHaveBeenCalled();
  });

  it("401 pada token disk: beralih ke token env yang berbeda sebelum login", async () => {
    const file = await tmpFile();
    await writeFile(file, JSON.stringify({ token: "token-lama-kedaluwarsa-1", loginAt: Date.now() }));
    const f = loginOk("x");
    const tm = new TokenManager(
      { ...base, MAGMA_TOKEN: "token-baru-dari-env-12345" },
      file,
      Date.now,
      f as unknown as typeof fetch,
    );
    const first = await tm.getToken();
    expect(await tm.refreshAfter401(first)).toBe("token-baru-dari-env-12345");
    expect(f).not.toHaveBeenCalled();
  });

  it("401 pada token env: login ulang, dan menyimpan token baru ke disk", async () => {
    const file = await tmpFile();
    const f = loginOk("token-login-baru-1234567");
    const tm = new TokenManager(
      { ...base, MAGMA_TOKEN: "token-dari-env-1234567890" },
      file,
      Date.now,
      f as unknown as typeof fetch,
    );
    const first = await tm.getToken();
    expect(await tm.refreshAfter401(first)).toBe("token-login-baru-1234567");
    expect(f).toHaveBeenCalledTimes(1);
    expect(JSON.parse(await readFile(file, "utf8")).token).toBe("token-login-baru-1234567");
  });

  it("tidak login lagi bila baru login kurang dari 1 jam (401)", async () => {
    const f = loginOk("token-awal-123456789012");
    const tm = new TokenManager(base, await tmpFile(), Date.now, f as unknown as typeof fetch);
    const t = await tm.getToken();
    await expect(tm.refreshAfter401(t)).rejects.toBeInstanceOf(MagmaAuthError);
    expect(f).toHaveBeenCalledTimes(1);
  });

  it("429 saat login: menghormati Retry-After dan tidak mencoba lagi", async () => {
    const f = vi.fn().mockResolvedValue(new Response("{}", { status: 429, headers: { "retry-after": "1800" } }));
    const tm = new TokenManager(base, await tmpFile(), Date.now, f as unknown as typeof fetch);
    await expect(tm.getToken()).rejects.toMatchObject({ retryAfterSec: 1800 });
    await expect(tm.getToken()).rejects.toBeInstanceOf(MagmaAuthError);
    expect(f).toHaveBeenCalledTimes(1);
  });

  it("login gagal selain 429 ditahan 5 menit, baru dicoba lagi", async () => {
    let now = 0;
    const f = vi.fn().mockRejectedValue(new Error("jaringan putus"));
    const tm = new TokenManager(base, await tmpFile(), () => now, f as unknown as typeof fetch);
    await expect(tm.getToken()).rejects.toThrow("jaringan putus");
    await expect(tm.getToken()).rejects.toBeInstanceOf(MagmaAuthError);
    expect(f).toHaveBeenCalledTimes(1);

    now = 5 * 60 * 1000 + 1;
    f.mockResolvedValue(new Response(JSON.stringify({ token: "token-setelah-jeda-12345" }), { status: 200 }));
    expect(await tm.getToken()).toBe("token-setelah-jeda-12345");
    expect(f).toHaveBeenCalledTimes(2);
  });
});
