export interface CacheEntry<T> {
  value: T;
  fetchedAt: number; // epoch ms
}

export interface Fetched<T> {
  value: T;
  fetchedAt: number;
  /** true bila upstream gagal dan yang dikembalikan adalah data tersimpan, atau data lebih tua dari staleAfter */
  stale: boolean;
}

/**
 * Cache TTL dengan dedupe request yang sedang berjalan dan fallback ke data lama
 * saat upstream gagal. Data lama selalu ditandai stale, tidak pernah tampil sebagai terkini
 * (Ketentuan Teknis 8.4).
 */
export class TtlCache {
  private store = new Map<string, CacheEntry<unknown>>();
  private inflight = new Map<string, Promise<unknown>>();

  constructor(
    private readonly staleAfterMs: number,
    private readonly now: () => number = Date.now,
  ) {}

  async get<T>(key: string, ttlMs: number, loader: () => Promise<T>): Promise<Fetched<T>> {
    const hit = this.store.get(key) as CacheEntry<T> | undefined;
    if (hit && this.now() - hit.fetchedAt < ttlMs) {
      return this.wrap(hit, false);
    }

    let pending = this.inflight.get(key) as Promise<T> | undefined;
    if (!pending) {
      pending = loader().finally(() => this.inflight.delete(key));
      this.inflight.set(key, pending);
    }

    try {
      const value = await pending;
      const entry: CacheEntry<T> = { value, fetchedAt: this.now() };
      this.store.set(key, entry);
      return this.wrap(entry, false);
    } catch (err) {
      if (hit) return this.wrap(hit, true);
      throw err;
    }
  }

  private wrap<T>(entry: CacheEntry<T>, failed: boolean): Fetched<T> {
    const tooOld = this.now() - entry.fetchedAt > this.staleAfterMs;
    return { value: entry.value, fetchedAt: entry.fetchedAt, stale: failed || tooOld };
  }
}
