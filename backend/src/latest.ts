/**
 * Proyeksi ringkas respons "terbaru" MAGMA untuk klien. Teks resmi tidak diubah maknanya:
 * hanya tag HTML dibuang (klien tidak merender HTML mentah) dan laporan panjang dipotong
 * menjadi kutipan yang selalu disertai tautan ke halaman sumber.
 */

const NAMED_ENTITIES: Record<string, string> = {
  nbsp: " ", amp: "&", lt: "<", gt: ">", quot: '"', apos: "'",
  ndash: "–", mdash: "\u2014", deg: "°", sup2: "²", ldquo: "“", rdquo: "”", lsquo: "‘", rsquo: "’",
  hellip: "…", plusmn: "±",
};

export function htmlToText(html: unknown): string {
  if (typeof html !== "string") return "";
  const text = html
    .replace(/<!--[\s\S]*?-->/g, "")
    .replace(/<(script|style)[\s\S]*?<\/\1>/gi, "")
    .replace(/<li[^>]*>/gi, "• ")
    .replace(/<\/(p|div|li|ol|ul|h[1-6])>/gi, "\n")
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<[^>]+>/g, "")
    .replace(/&#(\d+);/g, (m, n: string) => safeCodePoint(Number(n), m))
    .replace(/&#x([0-9a-f]+);/gi, (m, h: string) => safeCodePoint(parseInt(h, 16), m))
    .replace(/&([a-z0-9]+);/gi, (m, name: string) => NAMED_ENTITIES[name.toLowerCase()] ?? m);
  return text
    .replace(/[ \t]+/g, " ")
    .replace(/ ?\n ?/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

function safeCodePoint(n: number, fallback: string): string {
  return Number.isInteger(n) && n > 0 && n <= 0x10ffff ? String.fromCodePoint(n) : fallback;
}

export function excerpt(text: string, max: number): { text: string; truncated: boolean } {
  if (text.length <= max) return { text, truncated: false };
  const cut = text.slice(0, max);
  const lastSpace = cut.lastIndexOf(" ");
  return { text: `${cut.slice(0, lastSpace > max * 0.6 ? lastSpace : max)}…`, truncated: true };
}

type Obj = Record<string, unknown>;
const obj = (v: unknown): Obj => (v && typeof v === "object" ? (v as Obj) : {});
const str = (v: unknown): string | null => (typeof v === "string" ? v : null);
const num = (v: unknown): number | null => (typeof v === "number" ? v : null);
const inner = (body: unknown): Obj => obj(obj(body).data);

export function projectEarthquake(body: unknown) {
  const d = inner(body);
  return {
    id: str(d.id),
    judul: str(d.judul),
    magnitude: num(d.magnitude),
    kedalaman_km: num(d.kedalaman),
    lokasi: str(d.lokasi),
    waktu_lokal: str(d.local_datetime),
    zona_waktu: str(d.time_zone),
    berpotensi_tsunami: typeof d.berpotensi_tsunami === "boolean" ? d.berpotensi_tsunami : null,
    rekomendasi: htmlToText(d.rekomendasi),
    tautan: str(obj(d.share).url),
  };
}

export function projectGroundMovement(body: unknown) {
  const d = inner(body);
  const l = obj(d.laporan);
  const ex = excerpt(htmlToText(l.deskripsi), 600);
  return {
    id: str(l.id),
    judul: str(l.judul)?.replace(/\s+/g, " ").trim() ?? null,
    waktu_lokal: str(l.local_datetime),
    zona_waktu: str(l.time_zone),
    pelapor: str(l.pelapor),
    kutipan: ex.text,
    kutipan_terpotong: ex.truncated,
    tautan: str(obj(d.share).url),
  };
}

export function projectVona(body: unknown) {
  const d = inner(body);
  return {
    nomor: str(d.noticenumber),
    gunung: str(d.volcano),
    kode_warna: str(d.cu_code),
    kode_sebelumnya: str(d.prev_code),
    diterbitkan_utc: str(d.issued_utc),
    ringkasan: str(d.vas),
    deskripsi: str(d.description),
    tautan: str(obj(d.share).url),
  };
}

export function projectEruption(body: unknown) {
  const d = inner(body);
  const desc = obj(d.deskripsi);
  return {
    id: str(d.id),
    gunung: str(d.nama_gunung_api),
    level: str(d.tingkat_aktivitas),
    waktu_lokal: str(d.local_datetime),
    zona_waktu: str(d.time_zone),
    visual: htmlToText(desc.visual),
    instrumental: htmlToText(desc.instrumental),
    rekomendasi: htmlToText(d.rekomendasi),
    foto: str(d.foto),
    tautan: str(obj(d.share).url),
  };
}

/** Laporan aktivitas (VAR) terbaru: entri pertama dari daftar. */
export function projectActivityReport(body: unknown) {
  const data = obj(body).data;
  const first = obj(Array.isArray(data) ? data[0] : undefined);
  const gunung = obj(first.gunung_api);
  const report = obj(first.laporan_terakhir);
  const gempa = obj(report.gempa).deskripsi;
  return {
    gunung: str(gunung.nama),
    level: num(gunung.status),
    tanggal: str(report.tanggal),
    visual: htmlToText(obj(report.visual).deskripsi),
    klimatologi: htmlToText(obj(report.klimatologi).deskripsi),
    gempa: (Array.isArray(gempa) ? gempa : []).map((g) => htmlToText(g)).filter(Boolean),
    rekomendasi: htmlToText(report.rekomendasi),
    foto: str(obj(report.visual).foto),
    tautan: str(obj(first.share).url),
  };
}

/** Kode gunung dari daftar MAGMA berdasarkan nama resminya. */
export function volcanoCode(list: unknown, name: string): string | null {
  const wanted = name.trim().toLowerCase();
  const found = (Array.isArray(list) ? list : []).map(obj).find((v) => String(v.ga_nama_gapi ?? "").trim().toLowerCase() === wanted);
  const code = str(found?.ga_code);
  return code && /^[A-Z]{3}$/.test(code) ? code : null;
}
