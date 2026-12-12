# Jobs

Detail tahap 1: [`pembagian-tugas.md`](pembagian-tugas.md). Letak bahan pengumpulan: [`pengumpulan.md`](pengumpulan.md).
Diperbarui 13 Des 2026 sekitar 02.00 WIB. Status diambil dari PR di GitHub dan hasil uji di emulator, bukan dari ingatan.

| | Nama | Fokus |
|---|---|---|
| **A** | Arifin | Layanan titik aman (C#), Docker Compose, deploy server dengan HTTPS |
| **B** | El | Layar titik kumpul, tema dan gaya, peninjau PR |
| **C** | Nopal | Bukti data nyata, panduan dari MAGMA, kartu desa, status gunung api, dokumen pengumpulan |

## Status per 13 Des 2026 dini hari (semua PR di bawah sudah digabung ke `main`)

| Area | Status |
|---|---|
| Layanan titik aman C# (`/safe-points`), Docker Compose (#10, #13 lalu dibatalkan di #15) | digabung. Simpanan titik kumpul yang dibatalkan di #15 belum dikembalikan |
| Server publik HTTPS | hidup di `https://70-153-8-41.sslip.io`; `OVERPASS_URL` sudah diganti ke instance yang berfungsi (Malang, Jakarta, Yogyakarta mengembalikan 5 titik) |
| Layar titik kumpul, cache offline, label "data lama", profil rute jalan kaki (#12, #22, #24) | digabung |
| Tab Peta: satu tombol lapisan, footer ringkas (#25); lingkaran bahaya gunung api (#29) | digabung. Lapisan WMS MAGMA belum terbukti tergambar di peta |
| Gempa BMKG, cuaca Open-Meteo, notifikasi lokal (#26); animasi cuaca (#29) | digabung. Notifikasi hanya selama aplikasi terbuka |
| Status gunung api (#8), tab bawah (#11), panduan dari `rekomendasi` (#14), Kartu Siaga Desa (#16), Tentang (#17) | digabung |
| Bukti data asli dan `docs/demo.md` (#20), gerakan halus (#23) | digabung |
| Tampilan baru, peta topografi, PDF Kartu Siaga, grafik pita dan gelembung, tombol lokasi di tab Peta dan Siaga (#30) | digabung |
| Komponen dan lisensi (#19), ikon aplikasi (#21), catatan Overpass (#27), preset Malang (#28) | digabung |

## Sisa sampai pengumpulan

Tenggat formulir: **13 Des 23.45 WIB** (bukan 23.59). Target internal kirim sebelum 20.00. Bekukan fitur 12.00.
Kredensial MAGMA berakhir sekitar 13 Des 07.00 WIB (klaim `exp` pada kunci) atau 14 Des 07.00 menurut panitia; setelah itu data dari server bisa berupa cache berlabel "data lama". Rekam demo selagi data asli masih hidup.

**Semua (butuh keputusan manusia)**
- **Satu pintu login MAGMA.** Batas 1x per jam berlaku untuk kredensial yang sama, jadi login siapa pun menghabiskan jatah semua. Jangan login dari laptop, Codespaces, atau Vercel. Pakai server publik.
- **Cara menyerahkan kode:** repositori publik, atau zip di Google Drive dengan akses baca publik. Juri harus bisa mengakses lewat internet publik. Repositori masih privat; membuatnya publik butuh persetujuan tim. Baca NDA panitia dulu.
- Tanda tangan surat pengalihan hak ekonomi (3 anggota).
- Lengkapi `docs/penggunaan-ai.md` bagian Arifin dan El.
- Putuskan alamat aplikasi akhir untuk formulir dan README.

**A (Arifin)**
- Backend menahan percobaan login beberapa menit setelah gagal selain 429 (sekarang mengulang di setiap permintaan; bisa menghabiskan jatah login bersama).
- Saring titik kumpul yang tidak layak ("Gojek", "Grab", halte) di layanan C#; jadikan instance Overpass baru sebagai bawaan di `Options.cs`.
- Uji rute `/api/geofence` terhadap MAGMA langsung dan deploy; uji WMS dari browser sungguhan (risiko CORS).
- Pindai paket Flutter (belum ada hasil pemindaian).

**B (El)**
- Pastikan zona MAGMA benar-benar tampil di peta saat lapisan WMS dipilih.
- Tinjau #30 yang sudah digabung (menyentuh `theme.dart`, `ui_kit.dart`, `home_page.dart`, `map_card.dart`).
- Uji tampilan 320, 390, 768, dan 1280 px dengan teks besar.

**C (Nopal)**
- Tambahkan berkas lisensi font Inter ke `assets/fonts` dan `docs/komponen.md`.
- Uji mode pesawat (data tersimpan berlabel "data lama" setelah 30 menit) dan lihat hasil cetak PDF Kartu Siaga.
- Video demo 2 sampai 3 menit (opsional; dokumen bergambar sudah ada di `docs/demo.md`).
- Segarkan README sebelum kirim; perbarui `docs/pengumpulan.md`.

**Risiko yang diketahui**
- Teks MAGMA kadang terpotong di sumbernya (mis. berakhir "b*") dan ditampilkan apa adanya.
- Peta topografi memakai OpenTopoMap (server sukarelawan, ada batas pemakaian). Cukup untuk demo.
- Wilayah menurut MAGMA bisa berbeda dari kota yang dipilih (mis. Malang dilaporkan sebagai Gresik); layar memberi label sumbernya.
- Lingkaran bahaya adalah penyederhanaan dari teks rekomendasi, bukan zona resmi; layar menyatakan itu.
- CI memakai Flutter 3.50.3, lokal 3.38.9; assertion widget bisa muncul hanya di CI.

## Aturan singkat
- Satu orang, satu cabang. Jangan commit langsung ke `main`.
- Hanya pemilik berkas yang menyunting berkas itu. Perlu perubahan di berkas orang lain: minta lewat chat atau jelaskan di PR.
- `git fetch && git merge origin/main` sebelum mulai dan sebelum buka PR.
- Jangan commit `backend/.env`, `backend/.cache/`, `pubspec.lock`.
- Teks MAGMA tampil apa adanya. Tidak ada kata "aman", prediksi, atau skor buatan sendiri.
