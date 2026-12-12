/** Foto kejadian. Alamatnya hanya diambil dari respons MAGMA, tidak pernah dari klien. */
const MAX_BYTES = 4 * 1024 * 1024;

export interface Photo {
  type: string;
  body: Buffer;
}

export function allowedPhotoUrl(raw: string | null | undefined): URL | null {
  if (!raw) return null;
  let u: URL;
  try {
    u = new URL(raw);
  } catch {
    return null;
  }
  const ok = u.protocol === "https:" && u.host === "magma.vsi.esdm.go.id" && u.pathname.startsWith("/img/");
  return ok ? u : null;
}

export async function fetchPhoto(url: URL, fetcher: typeof fetch = fetch): Promise<Photo> {
  const res = await fetcher(url, { redirect: "error", signal: AbortSignal.timeout(10_000) });
  const type = res.headers.get("content-type")?.split(";")[0]?.trim() ?? "";
  if (!res.ok || !/^image\/(png|jpeg|webp)$/.test(type)) throw new Error("foto tidak tersedia");
  const body = Buffer.from(await res.arrayBuffer());
  if (body.length === 0 || body.length > MAX_BYTES) throw new Error("ukuran foto tidak wajar");
  return { type, body };
}
