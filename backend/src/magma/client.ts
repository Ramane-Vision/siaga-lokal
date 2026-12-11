import type { Config } from "../config.js";
import { MagmaAuthError, type TokenManager } from "./auth.js";

export class MagmaHttpError extends Error {
  constructor(
    readonly status: number,
    readonly retryAfterSec?: number,
  ) {
    super(`MAGMA HTTP ${status}`);
  }
}

/** Endpoint yang hanya boleh dipanggil: yang tercantum di dokumentasi resmi (Ketentuan Teknis 5.1). */
export const ALLOWED_PREFIXES = ["/api/v2/", "/api/public/geohazard/my-location", "/api/public/cap/"] as const;

export class MagmaClient {
  private lastCall = 0;

  constructor(
    private readonly cfg: Pick<Config, "MAGMA_BASE_URL">,
    private readonly tokens: TokenManager,
    private readonly doFetch: typeof fetch = fetch,
    private readonly minIntervalMs = 3000 / 10, // pagar kasar antar-request; cache adalah pengendali utama
  ) {}

  async getJson<T>(pathAndQuery: string, opts: { auth: boolean } = { auth: true }): Promise<T> {
    if (!ALLOWED_PREFIXES.some((p) => pathAndQuery.startsWith(p))) {
      throw new Error("Endpoint tidak diizinkan");
    }
    await this.throttle();

    const url = `${this.cfg.MAGMA_BASE_URL.replace(/\/$/, "")}${pathAndQuery}`;
    const call = async (token?: string) =>
      this.doFetch(url, {
        headers: { accept: "application/json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
        signal: AbortSignal.timeout(15_000),
      });

    let token = opts.auth ? await this.tokens.getToken() : undefined;
    let res = await call(token);

    if (res.status === 401 && opts.auth && token) {
      token = await this.tokens.refreshAfter401(token);
      res = await call(token);
    }
    if (!res.ok) {
      const retry = Number(res.headers.get("retry-after")) || undefined;
      throw new MagmaHttpError(res.status, retry);
    }
    return (await res.json()) as T;
  }

  private async throttle(): Promise<void> {
    const wait = this.lastCall + this.minIntervalMs - Date.now();
    this.lastCall = Date.now() + Math.max(wait, 0);
    if (wait > 0) await new Promise((r) => setTimeout(r, wait));
  }
}

export { MagmaAuthError };
