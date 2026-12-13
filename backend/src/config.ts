import { z } from "zod";

const emptyToUndefined = (v: unknown) => (v === "" ? undefined : v);

const schema = z.object({
  MAGMA_APP_ID: z.string().min(1, "MAGMA_APP_ID wajib diisi"),
  MAGMA_SECRET_KEY: z.string().min(1, "MAGMA_SECRET_KEY wajib diisi"),
  MAGMA_BASE_URL: z.string().url().default("https://vsi.esdm.go.id/data"),
  // Token Bearer awal (opsional). Untuk host tanpa disk permanen agar restart tidak memakai jatah login 1x/jam.
  MAGMA_TOKEN: z.preprocess(emptyToUndefined, z.string().min(20).optional()),
  PORT: z.coerce.number().int().default(8080),
  HOST: z.string().default("0.0.0.0"),
  CORS_ORIGINS: z.string().default("http://localhost:5000"),
  CACHE_TTL_STATUS: z.coerce.number().int().min(3).default(3600),
  CACHE_TTL_LATEST: z.coerce.number().int().min(3).default(3600),
  CACHE_TTL_LOCATION: z.coerce.number().int().min(3).default(3600),
  STALE_AFTER: z.coerce.number().int().min(60).default(7200),

  // Layanan titik aman (C#). Kosong = fitur nonaktif, rute /api/safe-points menjawab 503.
  SAFE_POINTS_URL: z.preprocess(emptyToUndefined, z.string().url().optional()),
  INTERNAL_KEY: z.preprocess(emptyToUndefined, z.string().min(16).optional()),
  SAFE_POINTS_EXCLUDE: z.string().default(""),
  CACHE_TTL_SAFEPOINTS: z.coerce.number().int().min(3).default(600),
});

export type Config = z.infer<typeof schema>;

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  const parsed = schema.safeParse(env);
  if (!parsed.success) {
    // Hanya cetak nama field, tidak pernah nilainya.
    const fields = parsed.error.issues.map((i) => `${i.path.join(".")}: ${i.message}`);
    throw new Error(`Konfigurasi tidak valid:\n- ${fields.join("\n- ")}`);
  }
  return parsed.data;
}
