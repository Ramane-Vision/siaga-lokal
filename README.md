# Siaga Lokal

Cek bahaya geologi di sekitar lokasi Anda, dari data resmi MAGMA Indonesia (PVMBG). Dibuat untuk MAGMA API Hackathon 2026.

![Tangkapan layar Siaga Lokal di HP: Beranda, Peta, Titik kumpul, Kejadian, Siaga](img/tampilan-hp.jpg)

> Tangkapan layar aplikasi Android yang berjalan dengan **data asli dari server**, diambil 13 Des 2026 dengan lokasi diatur ke Malang. Teks zona, level gunung api, dan kejadian berasal dari MAGMA saat itu. Titik kumpul dari OpenStreetMap, cuaca dari Open-Meteo.

Siaga Lokal **bukan kanal peringatan resmi PVMBG**. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.

## Apa yang bisa dilakukan

- **Zona bahaya di titik Anda.** Dari GPS, lokasi tersimpan (maksimal 3), atau pilihan manual. Teks zona dan tingkat ditampilkan apa adanya dari MAGMA, tanpa ditafsirkan ulang.
- **Jenis bahaya.** Gunung api, gerakan tanah, gempa bumi, dan tsunami. Sebuah jenis ditandai "tercatat" hanya bila MAGMA mengembalikan zona jenis itu untuk titik Anda. Titik tanpa zona tercatat ditulis jelas sebagai bukan jaminan keamanan.
- **Peta topografi** dengan posisi Anda, gunung api level II ke atas, dan **lingkaran bahaya gunung api**. Radius lingkaran adalah jarak terjauh yang disebut dalam rekomendasi MAGMA, jadi hanya penyederhanaan: bahaya sebenarnya bisa mengikuti sungai dan sektor tertentu, dan di luar lingkaran bukan berarti aman. Notifikasi masuk lingkaran hanya muncul selama aplikasi terbuka.
- **Titik kumpul terdekat dengan rute jalan kaki** (OpenStreetMap, rute OSRM), lengkap dengan zona MAGMA di tiap titik. Data titik kumpul di OpenStreetMap Indonesia jarang dan bisa memuat tempat berteduh biasa, jadi daftarnya bukan rekomendasi evakuasi resmi.
- **Kejadian terbaru.** Letusan, VONA, gempa bumi, dan gerakan tanah terbaru dari MAGMA, ditambah gempa dari BMKG, masing-masing dengan sumber dan umur datanya. Status gunung api ditampilkan per level.
- **Cuaca di lokasi** (hujan dan angin dari Open-Meteo) sebagai prakiraan model, bukan peringatan.
- **Notifikasi lokal** untuk kejadian baru (opsional, mati sampai dinyalakan). Dicek sekitar tiap 15 menit sehingga bisa terlambat, dan bukan pengganti peringatan resmi.
- **Kartu Siaga Desa.** Ringkasan satu layar berisi zona tercatat, umur data, dan kode QR lokasi. Bisa dibagikan dan diunduh sebagai PDF.
- **Tetap berguna saat sinyal hilang.** Hasil terakhir disimpan di perangkat dan selalu ditandai "data lama" bila sudah melewati 30 menit atau diambil dari cache.
- **Mudah dibaca.** Tombol minimal 48 px, teks bisa diperbesar sampai 160%, animasi mengikuti pengaturan "kurangi gerakan".

## Prinsip

- Semua permintaan ke MAGMA lewat backend. Kunci rahasia tidak pernah ada di aplikasi klien.
- Teks resmi tampil apa adanya. Tidak ada klaim "aman", prediksi, atau skor buatan sendiri.
- Setiap informasi kebencanaan membawa sumber, waktu pembaruan, dan penanda data lama.
- Akses MAGMA hanya ke endpoint yang terdokumentasi. BMKG, Open-Meteo, OpenStreetMap, dan OSRM adalah sumber pelengkap; BMKG dan Open-Meteo bisa dimatikan (`ENABLE_BMKG`, `ENABLE_OPENMETEO`). Hasil di-cache, tidak ada polling di bawah 3 detik, login MAGMA dipakai ulang (batas 1x per jam) dan login yang gagal ditahan 5 menit.
- Atribusi OpenStreetMap (ODbL) ada di peta dan footer. Tidak memakai logo PVMBG/ESDM/Badan Geologi.

## Arsitektur

```
Flutter (web / Android)  ->  Backend Node (Fastify, TypeScript)  ->  MAGMA API
        |                           |                             ->  BMKG, Open-Meteo
        | peta                      +-> /api/safe-points -> layanan titik aman (C#)
        v                                                     -> Overpass (OpenStreetMap), OSRM
  OpenTopoMap / OpenStreetMap
```

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter 3 (web dan Android), font Inter dan Plus Jakarta Sans dibundel |
| Backend | Node 20+, Fastify, Zod, cache TTL di memori |
| Layanan titik aman | C# (ASP.NET Core 8), tanpa paket NuGet pihak ketiga |
| Produksi | Docker Compose, Caddy (HTTPS otomatis) |

## Menjalankan untuk pengembangan

Prasyarat: Flutter SDK, Node 20+. Layanan titik aman (C#) dijalankan lewat Docker Compose; tanpa `SAFE_POINTS_URL`, fitur titik kumpul dinonaktifkan.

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

# APK Android (satu berkas per jenis prosesor, jauh lebih kecil)
cd app && flutter build apk --release --split-per-abi --dart-define=API_BASE=https://domain-anda.id
```

Caddy menyajikan aplikasi web dan meneruskan `/api/*` ke backend pada domain yang sama. Berkas rahasia (`backend/.env`, token MAGMA) tidak ikut ke repositori. Jangan menjalankan `docker compose down -v`: volume ikut terhapus bersama cache token MAGMA, dan login dibatasi 1x per jam.

## Struktur folder

```
app/        Aplikasi Flutter (lib/ui, lib/models, lib/state, lib/data, test/)
backend/    Proxy MAGMA, BMKG, Open-Meteo, geofence (src/routes, src/magma, cache, tes vitest)
safepoints/ Layanan titik aman C# (SafePoints.Api, SafePoints.Tests)
deploy/     Caddyfile
docs/       Kontrak layanan titik aman, jobs, demo, komponen, pengumpulan
img/        Tangkapan layar README, mockup desain
scripts/    build-web.sh
```

## Batas yang perlu diketahui

- Teks MAGMA kadang terpotong di sumbernya dan ditampilkan apa adanya.
- Lingkaran bahaya gunung api adalah penyederhanaan dari teks rekomendasi, bukan zona resmi.
- Titik kumpul dari OpenStreetMap bisa kosong atau memuat tempat berteduh biasa; bukan rekomendasi evakuasi.
- Wilayah menurut MAGMA bisa berbeda dari kota yang dipilih; layar menyebut sumbernya.
- Lapisan WMS MAGMA di peta dimatikan secara bawaan (`ENABLE_WMS`) karena belum terbukti tergambar.
- Notifikasi (kejadian dan lingkaran bahaya) tidak menggantikan peringatan resmi. Notifikasi lingkaran bahaya hanya selama aplikasi terbuka.
- Kredensial MAGMA berakhir sekitar 13 sampai 14 Des 2026. Sesudahnya data dari server bisa berupa cache berlabel "data lama".

## Rencana

Lihat [`docs/rencana-perbaikan.md`](docs/rencana-perbaikan.md). Yang belum ada:

- Peta offline per wilayah.
- Notifikasi lingkaran bahaya saat aplikasi tertutup (butuh izin lokasi "sepanjang waktu").

Mockup desain awal ada di folder [`img/`](img) (`01-beranda`, `02-titik-kumpul`, `03-offline`, `04-web-desktop`); itu rancangan, bukan tangkapan layar.

## Bahan pengumpulan

Letak dokumentasi, daftar komponen, hasil pemindaian kerentanan, penggunaan AI, dan demonstrasi ada di [`docs/pengumpulan.md`](docs/pengumpulan.md).

## Sumber data dan atribusi

- Data kebencanaan: MAGMA Indonesia, PVMBG.
- Gempa tambahan: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika).
- Prakiraan hujan dan angin: [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0, gratis untuk nonkomersial).
- Peta dan titik kumpul: © OpenStreetMap contributors (ODbL). Peta topografi: OpenTopoMap (CC-BY-SA), data SRTM. Rute jalan kaki: OSRM.
- Font Inter dan Plus Jakarta Sans: SIL Open Font License 1.1, lisensinya ada di `app/assets/fonts/`.
- Daftar komponen dan lisensinya: [`docs/komponen.md`](docs/komponen.md).

Lisensi kode proyek ini belum ditentukan.
