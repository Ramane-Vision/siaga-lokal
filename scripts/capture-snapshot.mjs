// Mengambil snapshot arsip dari server produksi untuk dibundel di aplikasi (app/assets/snapshot/snapshot.json).
// Dipakai aplikasi bila server tidak terjangkau; selalu ditampilkan dengan label "DATA ARSIP".
// Jalankan: node scripts/capture-snapshot.mjs [https://siagalokal.dev]
// Isi snapshot adalah jawaban asli server pada saat diambil, tanpa diubah selain penanda arsip yang ditambahkan aplikasi saat dipakai.
import { writeFileSync } from "node:fs";

const BASE = process.argv[2] ?? "https://siagalokal.dev";
// Sama dengan kPresetPlaces di app/lib/data/presets.dart.
const PLACES = [
  ["Cangkringan, Sleman (dekat Merapi)", -7.6, 110.4457],
  ["Candipuro, Lumajang (dekat Semeru)", -8.185, 113.04],
  ["Magelang, Jawa Tengah", -7.4797, 110.2177],
  ["Malang, Jawa Timur", -7.9797, 112.6304],
  ["Karangasem, Bali", -8.45, 115.61],
  ["Bandung, Jawa Barat", -6.9175, 107.6191],
];

async function get(path) {
  for (let i = 0; i < 3; i++) {
    try {
      const r = await fetch(BASE + path, { signal: AbortSignal.timeout(60_000) });
      if (r.status === 200) return await r.json();
      console.error(`  ${r.status} ${path}`);
    } catch (e) {
      console.error(`  gagal ${path}: ${e.message}`);
    }
    await new Promise((r) => setTimeout(r, 3000));
  }
  return null;
}

const q = (lat, lng) => `lat=${lat.toFixed(5)}&lng=${lng.toFixed(5)}`;
const out = { captured_at: new Date().toISOString(), base: BASE, global: {}, places: [], reports: {} };

for (const p of ["/api/latest", "/api/volcano/status", "/api/bmkg/quakes"]) out.global[p] = await get(p);

const gunung = new Set();
for (const [name, lat, lng] of PLACES) {
  console.log(name);
  const place = { name, lat, lng, responses: {} };
  const paths = {
    "/api/risk": `/api/risk?${q(lat, lng)}`,
    "/api/weather": `/api/weather?${q(lat, lng)}`,
    "/api/geofence": `/api/geofence?${q(lat, lng)}`,
    "/api/volcano/distances": `/api/volcano/distances?${q(lat, lng)}`,
    "/api/safe-points": `/api/safe-points?${q(lat, lng)}&radius_m=3000&limit=5`,
  };
  for (const [key, url] of Object.entries(paths)) place.responses[key] = await get(url);
  for (const z of place.responses["/api/geofence"]?.data?.zona ?? []) if (z.nama) gunung.add(z.nama);
  for (const g of place.responses["/api/volcano/distances"]?.data?.gunung ?? []) if (g.nama && g.jarak_km < 120) gunung.add(g.nama);
  out.places.push(place);
}
for (const n of gunung) {
  console.log("laporan", n);
  out.reports[n.toLowerCase()] = await get(`/api/volcano/report?nama=${encodeURIComponent(n)}`);
}
const kosong = [...Object.entries(out.global), ...out.places.flatMap((p) => Object.entries(p.responses))].filter(([, v]) => v == null);
if (kosong.length) console.error("TIDAK LENGKAP:", kosong.map(([k]) => k).join(", "));
writeFileSync(new URL("../app/assets/snapshot/snapshot.json", import.meta.url), JSON.stringify(out));
console.log("selesai, gunung:", [...gunung].join(", "));
