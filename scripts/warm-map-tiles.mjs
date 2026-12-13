// Memanaskan ubin lapisan peta MAGMA untuk demo: selagi MAGMA menjawab, ambil ubin sekitar Merapi, Malang, dan Magelang
// lewat proxy server kita. Server menyimpannya di disk, sehingga tetap tampil (berlabel "tersimpan") bila MAGMA berhenti menjawab.
// Pakai: node scripts/warm-map-tiles.mjs [https://siagalokal.dev] [--dry]
// Aturan: jarak minimal 3 detik antar permintaan yang benar-benar sampai ke MAGMA, dan berhenti pada kegagalan pertama.
// Jangan dijalankan berulang rapat, dan jangan dipakai untuk menembus pemblokiran: bila MAGMA menolak, skrip langsung berhenti.
const args = process.argv.slice(2);
const DRY = args.includes("--dry");
const BASE = args.find((a) => a.startsWith("http")) ?? "https://siagalokal.dev";
const GAP_MS = 3000;
const WORLD = 20037508.342789244;

const now = new Date();
const LAYERS = [
  "pmbgi:KRB_GA_2023_KSP",
  "pmbgi:ga_rek",
  "pmbgi:zkgt_indonesia",
  `pmbgi:prakiraan_${now.getUTCFullYear()}_${now.getUTCMonth() + 1}`,
];
const PLACES = [
  ["Merapi", -7.54, 110.446],
  ["Malang", -7.9797, 112.6304],
  ["Magelang", -7.4797, 110.2177],
];

function tileOf(lat, lng, z) {
  const n = 2 ** z;
  const x = Math.floor(((lng + 180) / 360) * n);
  const rad = (lat * Math.PI) / 180;
  const y = Math.floor(((1 - Math.log(Math.tan(rad) + 1 / Math.cos(rad)) / Math.PI) / 2) * n);
  return { x, y, z };
}

// Zoom 8 sampai 10: ubin tengah; zoom 11: 3 x 3 di sekitar tengah. Dedupe antar lokasi yang berdekatan.
const tiles = new Map();
for (const [, lat, lng] of PLACES) {
  for (const z of [8, 9, 10, 11]) {
    const c = tileOf(lat, lng, z);
    const r = z === 11 ? 1 : 0;
    for (let dx = -r; dx <= r; dx++) for (let dy = -r; dy <= r; dy++) tiles.set(`${z}/${c.x + dx}/${c.y + dy}`, { z, x: c.x + dx, y: c.y + dy });
  }
}

function bbox({ z, x, y }) {
  const span = (WORLD * 2) / 2 ** z;
  const west = -WORLD + x * span;
  const north = WORLD - y * span;
  return [west, north - span, west + span, north].map((n) => String(Number(n.toFixed(3)))).join(",");
}

function url(layer, t) {
  const q = new URLSearchParams({
    service: "WMS", request: "GetMap", version: "1.1.1", layers: layer, styles: "", format: "image/png",
    srs: "EPSG:3857", transparent: "true", width: "256", height: "256", bbox: bbox(t),
  });
  return `${BASE}/api/map-layer/wms?${q}`;
}

console.log(`${LAYERS.length} lapisan x ${tiles.size} ubin = ${LAYERS.length * tiles.size} permintaan (maksimal), jeda ${GAP_MS / 1000} detik untuk yang ke MAGMA`);
if (DRY) process.exit(0);

let fromMagma = 0;
let cached = 0;
for (const layer of LAYERS) {
  for (const t of tiles.values()) {
    let res;
    try {
      res = await fetch(url(layer, t), { signal: AbortSignal.timeout(30_000) });
    } catch (e) {
      console.error(`BERHENTI: ${layer} ${t.z}/${t.x}/${t.y} gagal (${e.message})`);
      process.exit(1);
    }
    const state = res.headers.get("x-cache");
    if (res.status !== 200 || state === "stale") {
      console.error(`BERHENTI pada kegagalan pertama: ${layer} ${t.z}/${t.x}/${t.y} HTTP ${res.status} x-cache=${state ?? "-"}. Tersimpan sejauh ini: ${fromMagma} baru, ${cached} sudah ada.`);
      process.exit(1);
    }
    if (state === "hit") {
      cached++;
      continue;
    }
    fromMagma++;
    await new Promise((r) => setTimeout(r, GAP_MS));
  }
  console.log(`selesai ${layer}`);
}
console.log(`Selesai. Baru diambil dari MAGMA: ${fromMagma}, sudah tersimpan: ${cached}.`);
