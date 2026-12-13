import { chmod, mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import type { Config } from "../config.js";

interface StoredToken {
  token: string;
  loginAt: number; // epoch ms
}

const LOGIN_INTERVAL_MS = 60 * 60 * 1000; // login dibatasi 1 kali per jam per kredensial
// Jeda setelah login gagal selain 429 (kredensial ditolak, server galat, jaringan putus). Tanpa ini
// setiap permintaan pengguna mencoba login lagi dan bisa menghabiskan jatah login bersama.
const FAILED_LOGIN_HOLD_MS = 5 * 60 * 1000;

export class MagmaAuthError extends Error {
  constructor(
    message: string,
    readonly retryAfterSec?: number,
  ) {
    super(message);
  }
}

/**
 * Menyimpan token Bearer dan memakainya ulang. Login hanya dilakukan bila belum ada token,
 * dan tidak pernah lebih sering dari 1 kali per jam. Token disimpan di berkas lokal (mode 0600,
 * di-gitignore) agar restart server saat pengembangan tidak menghabiskan jatah login.
 */
export class TokenManager {
  private current: StoredToken | null = null;
  private loading: Promise<string> | null = null;
  private blockedUntil = 0;

  constructor(
    private readonly cfg: Pick<Config, "MAGMA_APP_ID" | "MAGMA_SECRET_KEY" | "MAGMA_BASE_URL"> & {
      /** Token awal opsional (env MAGMA_TOKEN) untuk server tanpa disk permanen. */
      MAGMA_TOKEN?: string | undefined;
    },
    private readonly cacheFile = path.resolve(".cache", "token.json"),
    private readonly now: () => number = Date.now,
    private readonly doFetch: typeof fetch = fetch,
  ) {}

  async getToken(): Promise<string> {
    if (!this.current) this.current = await this.readFromDisk();
    // Urutan: token di disk (hasil login/refresh terbaru) > token awal dari env > login baru.
    if (!this.current && this.cfg.MAGMA_TOKEN) this.current = this.seedFromEnv();
    if (this.current) return this.current.token;
    return this.login();
  }

  /** loginAt = 0: waktu login asli tidak diketahui, jadi 401 boleh memicu login ulang (429 ditangani). */
  private seedFromEnv(): StoredToken {
    return { token: this.cfg.MAGMA_TOKEN as string, loginAt: 0 };
  }

  /** Dipanggil saat API menjawab 401. Login ulang hanya bila sudah lewat 1 jam sejak login terakhir. */
  async refreshAfter401(rejectedToken: string): Promise<string> {
    if (this.current && this.current.token !== rejectedToken) return this.current.token;
    // Token di env bisa lebih baru dari yang tersimpan (mis. diganti manual): coba itu sebelum login.
    if (this.cfg.MAGMA_TOKEN && this.cfg.MAGMA_TOKEN !== rejectedToken) {
      this.current = this.seedFromEnv();
      return this.current.token;
    }
    const last = this.current?.loginAt ?? 0;
    const wait = last + LOGIN_INTERVAL_MS - this.now();
    if (wait > 0) {
      throw new MagmaAuthError("Token ditolak, tetapi batas login 1x/jam belum lewat", Math.ceil(wait / 1000));
    }
    this.current = null;
    return this.login();
  }

  private login(): Promise<string> {
    if (this.loading) return this.loading;
    const waitMs = this.blockedUntil - this.now();
    if (waitMs > 0) {
      return Promise.reject(new MagmaAuthError("Login sedang ditahan", Math.ceil(waitMs / 1000)));
    }
    this.loading = this.doLogin()
      .catch((err: unknown) => {
        // 429 sudah memasang jeda sendiri yang lebih panjang; jangan diperpendek.
        this.blockedUntil = Math.max(this.blockedUntil, this.now() + FAILED_LOGIN_HOLD_MS);
        throw err;
      })
      .finally(() => {
        this.loading = null;
      });
    return this.loading;
  }

  private async doLogin(): Promise<string> {
    const loginUrl = new URL(`${this.cfg.MAGMA_BASE_URL.replace(/\/$/, "")}/api/login/stakeholder`);
    loginUrl.searchParams.set("app_id", this.cfg.MAGMA_APP_ID);
    loginUrl.searchParams.set("secret_key", this.cfg.MAGMA_SECRET_KEY);

    const res = await this.doFetch(loginUrl, { method: "POST", signal: AbortSignal.timeout(15_000) });

    if (res.status === 429) {
      const retry = Number(res.headers.get("retry-after")) || 3600;
      this.blockedUntil = this.now() + retry * 1000;
      throw new MagmaAuthError("Batas login tercapai (429)", retry);
    }
    if (!res.ok) {
      // Tidak menyertakan URL/body agar secret tidak bocor ke log.
      throw new MagmaAuthError(`Login MAGMA gagal (HTTP ${res.status})`);
    }

    const body = (await res.json()) as { token?: string };
    if (!body.token) throw new MagmaAuthError("Respons login tidak berisi token");

    this.current = { token: body.token, loginAt: this.now() };
    await this.writeToDisk(this.current);
    return body.token;
  }

  private async readFromDisk(): Promise<StoredToken | null> {
    try {
      const raw = JSON.parse(await readFile(this.cacheFile, "utf8")) as StoredToken;
      return raw.token ? raw : null;
    } catch {
      return null;
    }
  }

  private async writeToDisk(t: StoredToken): Promise<void> {
    try {
      await mkdir(path.dirname(this.cacheFile), { recursive: true });
      await writeFile(this.cacheFile, JSON.stringify(t), { mode: 0o600 });
      await chmod(this.cacheFile, 0o600);
    } catch {
      // Gagal menyimpan ke disk tidak fatal; token tetap ada di memori.
    }
  }
}
