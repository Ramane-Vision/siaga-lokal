import { z } from "zod";

const schema = z.object({
  MAGMA_APP_ID: z.string().min(1, "MAGMA_APP_ID wajib diisi"),
  MAGMA_SECRET_KEY: z.string().min(1, "MAGMA_SECRET_KEY wajib diisi"),
  MAGMA_BASE_URL: z.string().url().default("https://vsi.esdm.go.id/data"),
  PORT: z.coerce.number().int().default(8080),
  HOST: z.string().default("0.0.0.0"),
  CORS_ORIGINS: z.string().default("http://localhost:5000"),
  CACHE_TTL_STATUS: z.coerce.number().int().min(3).default(300),
  CACHE_TTL_LATEST: z.coerce.number().int().min(3).default(300),
  CACHE_TTL_LOCATION: z.coerce.number().int().min(3).default(600),
  STALE_AFTER: z.coerce.number().int().min(60).default(1800),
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
