# Jobs

Detail lengkap: [`pembagian-tugas.md`](pembagian-tugas.md).

| | Nama | Tugas |
|---|---|---|
| **A** | Arifin | Layanan titik aman (C#), Docker Compose, deploy server dengan HTTPS |
| **B** | El | Layar titik kumpul, tiga titik pasang di `home_page.dart`, tema dan gaya |
| **C** | Nopal | Bukti data nyata untuk demo, panduan dari MAGMA, Kartu Siaga Desa, status gunung api, uji kinerja |

## Mulai sekarang
- **Arifin:** layanan C# `GET /safe-points` sesuai `docs/layanan-titik-aman.md`.
- **El:** tiga titik pasang di `home_page.dart` (dalam 1 jam), lalu layar titik kumpul dengan data tiruan.
- **Nopal:** ambil tangkapan layar dan rekaman demo dari data MAGMA nyata **hari ini** (kredensial bisa kedaluwarsa 13 Des 07.00 WIB), lalu panduan tindakan dari `rekomendasi`.

## Aturan singkat
- Satu orang, satu cabang. Jangan commit langsung ke `main`.
- Hanya pemilik berkas yang menyunting berkas itu. Perlu perubahan di berkas orang lain: minta lewat chat.
- `git fetch && git merge origin/main` sebelum mulai dan sebelum buka PR.
- Jangan commit `backend/.env`, `backend/.cache/`, `pubspec.lock`.
- Teks MAGMA tampil apa adanya. Tidak ada kata "aman", prediksi, atau skor buatan sendiri.
