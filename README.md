# Siaga Lokal

Cek bahaya geologi di sekitar lokasi Anda, dari data resmi MAGMA Indonesia (PVMBG). Dibuat untuk MAGMA API Hackathon 2026.

![Tampilan web dan HP Siaga Lokal](img/mockup.png)

> Gambar di atas adalah tangkapan layar aplikasi yang berjalan dalam **mode data tiruan**. Nama zona, tingkat, dan kejadian di dalamnya adalah contoh, bukan data resmi MAGMA.

Siaga Lokal **bukan kanal peringatan resmi PVMBG**. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.

## Apa yang bisa dilakukan

- **Zona bahaya di titik Anda.** Dari GPS, lokasi tersimpan (maksimal 3), atau pilihan manual. Teks zona dan tingkat ditampilkan apa adanya dari MAGMA, tanpa ditafsirkan ulang.
- **Diagram jenis bahaya.** Gunung api, gerakan tanah, gempa bumi, dan tsunami. Sebuah jenis ditandai "tercatat" hanya bila MAGMA mengembalikan zona jenis itu untuk titik Anda. Titik tanpa zona tercatat ditulis jelas sebagai bukan jaminan keamanan.
- **Peta.** Dasar OpenStreetMap dengan lapisan WMS resmi MAGMA (lewat backend, `/api/wms`) yang bisa dinyalakan satu per satu, lengkap dengan legenda. Gunung api level II ke atas dan titik kumpul bisa diketuk.
- **Kejadian terbaru.** Notifikasi VONA, gempa bumi, dan laporan gerakan tanah terbaru, masing-masing dengan sumber dan umur datanya.
- **Tetap berguna saat sinyal hilang.** Hasil terakhir disimpan di perangkat dan selalu ditandai "data lama" bila sudah melewati 30 menit atau diambil dari cache.
- **Responsif.** Tata letak HP dan desktop berpindah di 900 px, tombol minimal 48 px, teks bisa diperbesar sampai 160%.

## Prinsip

- Semua permintaan ke MAGMA lewat backend. Kunci rahasia tidak pernah ada di aplikasi klien.
- Teks resmi tampil apa adanya. Tidak ada klaim "aman", prediksi, atau skor buatan sendiri.
- Setiap informasi kebencanaan membawa sumber, waktu pembaruan, dan penanda data lama.
- Akses MAGMA hanya ke endpoint yang terdokumentasi. BMKG dan Open-Meteo adalah sumber pelengkap yang bisa dimatikan (`ENABLE_BMKG`, `ENABLE_OPENMETEO`). Hasil di-cache, tidak ada polling di bawah 3 detik, login dipakai ulang (batas 1x per jam).
- Atribusi OpenStreetMap (ODbL) ada di peta dan footer. Tidak memakai logo PVMBG/ESDM/Badan Geologi.

## Arsitektur

```
Flutter (web / Android)  ->  Backend Node (Fastify, TypeScript)  ->  MAGMA API
        |                           |
        | peta dasar                +-> /api/safe-points -> layanan titik aman (C#, belum jadi)
        v                           +-> /api/wms -> lapisan peta MAGMA (cache 1 jam)
  OpenStreetMap
```

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter 3 (web dan Android), font Inter dibundel |
| Backend | Node 20+, Fastify, Zod, cache TTL di memori |
| Produksi | Docker Compose, Caddy (HTTPS otomatis) |

## Menjalankan untuk pengembangan

Prasyarat: Flutter SDK, Node 20+.

### 1. Mode data tiruan (tanpa backend dan tanpa kunci MAGMA)

```bash
cd app
flutter pub get
flutter run -d chrome --web-port 5000
```

Tanpa `API_BASE`, aplikasi memakai data tiruan dan menampilkan pita "MODE DATA TIRUAN".

### 2. Dengan data MAGMA sungguhan

Terminal A, backend:

```bash
cd backend
cp ../.env.example .env     # isi MAGMA_APP_ID dan MAGMA_SECRET_KEY dari panitia
npm install
npm run dev                 # http://localhost:8080
```

Terminal B, aplikasi:

```bash
cd app
flutter run -d chrome --web-port 5000 --dart-define=API_BASE=http://localhost:8080
```

Pakai `--web-port 5000`: `CORS_ORIGINS` bawaan hanya mengizinkan `localhost:5000` dan `localhost:8080`.

`backend/.env` berisi kredensial tim. Jangan di-commit dan jangan dibagikan di luar tim.

### Tes

```bash
cd app && flutter test && flutter analyze
cd backend && npm test && npm run typecheck
```

### Build dan deploy

```bash
API_BASE=https://domain-anda.id ./scripts/build-web.sh
SITE_ADDRESS=domain-anda.id docker compose up -d --build
```

Caddy menyajikan aplikasi web dan meneruskan `/api/*` ke backend pada domain yang sama.

## Struktur folder

```
app/        Aplikasi Flutter (lib/ui, lib/models, lib/state, lib/data, test/)
backend/    Proxy MAGMA (src/routes, src/magma, cache, tes vitest)
deploy/     Caddyfile
docs/       Kontrak layanan titik aman, rencana perbaikan
img/        Mockup dan gambar README
scripts/    build-web.sh
```

## Rencana

Lihat [`docs/rencana-perbaikan.md`](docs/rencana-perbaikan.md). Yang belum ada:

- Layar titik kumpul terdekat dengan rute (butuh layanan C#, kontraknya di [`docs/layanan-titik-aman.md`](docs/layanan-titik-aman.md)).
- Kartu Siaga Desa yang bisa dicetak atau dibuka tanpa sinyal.
- Peta offline per wilayah.

### Rancangan tampilan fitur berikutnya

Mockup desain (bukan tangkapan layar aplikasi), menunjukkan fitur yang masih direncanakan.

| Beranda HP | Titik kumpul | Mode offline |
|---|---|---|
| ![Mockup beranda HP](img/01-beranda.png) | ![Mockup titik kumpul](img/02-titik-kumpul.png) | ![Mockup mode offline](img/03-offline.png) |

![Mockup web desktop](img/04-web-desktop.png)

## Bahan pengumpulan

Letak dokumentasi, daftar komponen, hasil pemindaian kerentanan, penggunaan AI, dan demonstrasi ada di [`docs/pengumpulan.md`](docs/pengumpulan.md).

## Sumber data dan atribusi

- Data kebencanaan: MAGMA Indonesia, PVMBG.
- Gempa tambahan: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika).
- Prakiraan hujan dan angin: [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0, gratis untuk nonkomersial).
- Peta: © OpenStreetMap contributors (ODbL).
- Font Inter: SIL Open Font License 1.1, lihat `app/assets/fonts/Inter-LICENSE.txt`.

Lisensi kode proyek ini belum ditentukan.
