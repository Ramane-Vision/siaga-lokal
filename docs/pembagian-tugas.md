# Pembagian tugas (3 developer)

Disusun 12 Des 2026. Tujuannya satu: **tidak ada dua orang yang menyunting berkas yang sama**, dan setiap orang bisa mulai sekarang tanpa menunggu yang lain.

## Batas waktu yang menentukan urutan
- Kredensial MAGMA: panitia menulis berlaku sampai **14 Des 07.00 WIB**, tetapi klaim `exp` di dalam secret key sendiri tertulis **13 Des 07.00 WIB**. Anggap yang lebih awal sampai panitia mengonfirmasi.
- Karena itu: **ambil bukti data nyata dulu** (tangkapan layar, rekaman demo) sebelum mengerjakan fitur baru.
- Prioritas: `MUST` harus ada di demo, `SHOULD` bila waktu cukup, `COULD` bonus.

## Aturan kerja bersama
1. Satu orang, satu cabang: `dev-a/...`, `dev-b/...`, `dev-c/...`. Jangan commit langsung ke `main`.
2. Sebelum mulai dan sebelum buka PR: `git fetch && git merge origin/main`. PR kecil, satu topik, digabung sering.
3. **Hanya pemilik berkas yang boleh menyunting berkas itu.** Perlu perubahan di berkas orang lain: minta lewat chat, atau ajukan PR kecil kepada pemiliknya.
4. Berkas bersama dan pemiliknya:

| Berkas | Pemilik | Catatan |
|---|---|---|
| `app/lib/ui/home_page.dart`, `app/lib/main.dart` | **B** | Titik pasang semua fitur baru. Lihat "Titik pasang" di bawah |
| `app/lib/ui/theme.dart`, `app/lib/ui/widgets/ui_kit.dart` | **B** | Gaya terkunci. Usulan perubahan lewat B |
| `app/lib/data/repository.dart`, `mock_repository.dart`, `local_store.dart` | siapa pun, **tambah method saja** | Jangan mengubah yang sudah ada |
| `app/pubspec.yaml` | siapa pun, **tambah saja** | Satu dependensi per PR, merge `main` dulu |
| `backend/src/routes/api.ts` | **C** | Rute baru di berkas terpisah, C yang mendaftarkan |
| `docker-compose.yml`, `deploy/` | **A** | |
| `docs/` | pemilik fiturnya | |

5. Jangan commit `backend/.env`, `backend/.cache/`, `pubspec.lock`, `analysis_options.yaml` (diubah otomatis oleh versi Flutter lain).
6. Setiap PR: `flutter test`, `flutter analyze`, `npm test` lolos. Teks MAGMA tampil apa adanya, tidak ada kata "aman", tidak ada prediksi atau skor buatan sendiri.

## Titik pasang (agar tidak berebut `home_page.dart`)
B menambahkan **hari ini** tiga pintu kosong di `home_page.dart`, lalu tidak ada orang lain yang menyentuh berkas itu:
- `SafePointsSection` (milik B, isi sementara data tiruan)
- `VolcanoStatusSection` (milik C, kerangka kosong dulu)
- tombol "Kartu Siaga Desa" yang membuka `CardPage` (milik C, kerangka kosong dulu)

Pemilik fitur hanya mengisi widget di berkas mereka sendiri. `home_page.dart` tidak berubah lagi.

---

## Developer A: layanan titik aman dan infrastruktur
Berkas: `safepoints/` (baru), `docker-compose.yml`, `deploy/`, `backend/src/safepoints*.ts`, `docs/layanan-titik-aman.md`, `docs/komponen.md`.

| # | Tugas | Prioritas | Selesai bila |
|---|---|---|---|
| A1 | Layanan C# (ASP.NET Core) `GET /safe-points` sesuai kontrak di `docs/layanan-titik-aman.md`: Overpass, OSRM, cek zona lewat `/api/risk` Node, cache per sel koordinat 24 jam, header `X-Internal-Key` | MUST | contoh `curl` mengembalikan JSON sesuai `docs/fixtures/safe-points.sample.json`; tes unit untuk parsing Overpass |
| A2 | Masukkan ke `docker-compose.yml`, Dockerfile, variabel `SAFE_POINTS_URL` dan `INTERNAL_KEY`, daftar paket NuGet dan lisensi di `docs/komponen.md`, `dotnet list package --vulnerable` bersih | MUST | `docker compose up` menjalankan ketiganya |
| A3 | **Deploy ke VPS** (Indonesia atau Singapura) dengan HTTPS Caddy dan `backend/.env`. Jaringan rumah tertentu tidak bisa menjangkau MAGMA, server ini jaminan demo | MUST | alamat publik menampilkan data nyata |
| A4 | Rencana cadangan: bila C# belum jadi pada **13 Des 12.00 WIB**, putuskan bersama apakah titik aman dibuat di Node (Overpass+OSRM) agar demo tetap jalan | SHOULD | keputusan tertulis di grup |
| A5 | `Cache-Control`/`ETag` pada `/api/risk` dan `/api/safe-points` | COULD | respons 304 pada permintaan ulang |

Mulai sekarang tanpa menunggu siapa pun: kontrak dan contoh JSON sudah ada.

## Developer B: layar titik kumpul dan titik pasang aplikasi
Berkas: `app/lib/ui/home_page.dart`, `app/lib/main.dart`, `app/lib/ui/theme.dart`, `app/lib/ui/widgets/ui_kit.dart`, dan berkas baru: `app/lib/models/safe_point.dart`, `app/lib/data/safe_points_repository.dart`, `app/lib/state/safe_points_controller.dart`, `app/lib/ui/safe_points/`.

| # | Tugas | Prioritas | Selesai bila |
|---|---|---|---|
| B1 | Tiga titik pasang di `home_page.dart` (lihat atas), **dalam 1 jam**, supaya A dan C tidak menunggu | MUST | PR digabung, tes lolos |
| B2 | Model dan repository titik aman, **dengan data tiruan lebih dulu** mengikuti `docs/fixtures/safe-points.sample.json` (tidak menunggu A) | MUST | layar berjalan tanpa server |
| B3 | Layar Titik Kumpul: daftar terdekat, peta dengan rute (`geometry` urutan `[lat,lng]`), jarak dan durasi berlabel "rute OSRM", zona per titik. Titik tanpa zona ditulis "tidak tercatat", bukan "aman". `route: null` jatuh ke jarak garis lurus | MUST | sesuai `img/02-titik-kumpul.png`, tanpa overflow di 320 dan 1280 px |
| B4 | Cache titik aman di `LocalStore` (per lokasi), label umur data, pita offline | SHOULD | mode pesawat tetap menampilkan titik terakhir dengan label data lama |
| B5 | Sambungkan ke `/api/safe-points` sungguhan begitu A3 siap | MUST | data nyata tampil |
| B6 | Pengelola gaya: tinjau PR UI orang lain terhadap tema, uji layar 320/390/768/1280 | SHOULD | |

## Developer C: konten resmi, kartu desa, dan bukti demo
Berkas: `app/lib/ui/widgets/guidance_card.dart`, `risk_card.dart`, `latest_card.dart`, `app/lib/models/risk.dart`, `latest.dart`, `backend/src/latest.ts`, `backend/src/routes/` (berkas baru), dan baru: `app/lib/ui/card/` (Kartu Siaga Desa), `app/lib/ui/volcano/`.

| # | Tugas | Prioritas | Selesai bila |
|---|---|---|---|
| C1 | **Ambil bukti data nyata hari ini**: tangkapan layar dan rekaman layar demo dari data MAGMA asli, simpan di `img/` dan folder tim. Kredensial bisa kedaluwarsa | MUST | berkas ada sebelum 13 Des 07.00 WIB |
| C2 | Panduan tindakan dari field `rekomendasi` MAGMA (backend sudah menyediakannya untuk gempa) lengkap dengan sumber dan umur data, menggantikan "Panduan resmi belum dimuat". Teks tidak diubah | MUST | kartu panduan berisi teks resmi |
| C3 | Status gunung api dari `/api/volcano/status` (sudah berfungsi): daftar per level dengan tanggal. Level tampil apa adanya | SHOULD | bagian `VolcanoStatusSection` terisi |
| C4 | Kartu Siaga Desa **versi pertama tanpa titik aman**: zona hasil, umur data, disclaimer, tautan `geo:` dalam QR, tombol cetak/PDF dan bagikan lewat intent `sms:` atau share bawaan. Tanpa server baru, tanpa akun | MUST | halaman bisa dicetak dan dibuka offline |
| C5 | Tambahkan titik kumpul ke kartu setelah B3 selesai | SHOULD | kartu memuat titik terdekat dan QR rute |
| C6 | Uji kinerja: ukuran payload, waktu muat pada jaringan 2G tertahan dan perangkat murah, demo mode pesawat. Catat angkanya untuk presentasi | SHOULD | tabel angka di `docs/` |
| C7 | Slide "keterbatasan yang kami sadari" dan kutipan satu pengguna nyata (BPBD, kepala desa, atau warga dekat gunung) | COULD | |

## Urutan dan ketergantungan
```
Hari ini     A1 mulai  | B1 (1 jam) lalu B2, B3 | C1 lalu C2
13 Des pagi  A2, A3    | B4                     | C4
13 Des siang A4 (putusan)| B5 begitu A3 siap    | C3, C5, C6
Terakhir     semua: uji bersama di server nyata, rekam demo, bekukan fitur
```
Ketergantungan nyata hanya tiga: B1 mendahului C dan A menyentuh aplikasi, B3 mendahului C5, dan A3 mendahului B5.

## Bila ada yang tersendat
Katakan di grup dalam 30 menit, jangan diam. Tugas `MUST` boleh dipindah ke orang yang sedang longgar. Jangan mengerjakan tugas orang lain tanpa memberi tahu, agar berkas tidak bentrok.
