# Jobs

Detail tahap 1: [`pembagian-tugas.md`](pembagian-tugas.md). Letak bahan pengumpulan: [`pengumpulan.md`](pengumpulan.md).
Diperbarui 13 Des 2026 dini hari. Status diambil dari PR di GitHub dan hasil uji di emulator, bukan dari ingatan.

| | Nama | Fokus |
|---|---|---|
| **A** | Arifin | Layanan titik aman (C#), Docker Compose, deploy server dengan HTTPS |
| **B** | El | Layar titik kumpul, tema dan gaya, peninjau PR |
| **C** | Nopal | Bukti data nyata, panduan dari MAGMA, kartu desa, status gunung api, dokumen pengumpulan |

## Status tahap 1

| Tugas | Status |
|---|---|
| A1 layanan C# `/safe-points`, A2 Docker Compose | digabung (PR #10) |
| A3 deploy dengan HTTPS | server publik hidup; data bertoken menunggu login MAGMA (lihat "Satu pintu login") |
| A5 ETag dan cache disk titik kumpul | PR #13 terbuka |
| B1 tiga titik pasang, B2 data titik aman | digabung (PR #4, #9) |
| B3 layar titik kumpul | PR #12 terbuka |
| B4 cache titik aman, B5 sambung ke server nyata | belum |
| C2 panduan dari `rekomendasi` | selesai di cabang, PR menyusul |
| C3 status gunung api | digabung (PR #8) |
| Navigasi bawah empat tab di ponsel | digabung (PR #11) |
| C1 bukti data nyata, C4 Kartu Siaga Desa | belum |

## Tahap 2: sisa sampai pengumpulan

Tenggat formulir: **13 Des 23.45 WIB** (bukan 23.59). Target internal kirim sebelum 20.00. Bekukan fitur 12.00.

**Semua**
- **Satu pintu login MAGMA.** Batas 1x per jam berlaku untuk kredensial yang sama, jadi login siapa pun menghabiskan jatah semua. Jangan login dari laptop, Codespaces, atau Vercel. Pakai server publik saja.
- Tanda tangan surat pengalihan hak ekonomi (3 anggota) dan lengkapi `docs/penggunaan-ai.md` bagian masing-masing.
- Putuskan cara menyerahkan kode: repositori publik, atau zip di Google Drive dengan akses baca publik. Juri harus bisa mengakses lewat internet publik.

**A (Arifin)**
- Satu backend produksi dengan `MAGMA_TOKEN` di server, bukan login berulang. Bangun ulang web dan APK dengan `API_BASE` produksi.
- Uji WMS dari browser sungguhan (risiko CORS). Isi `docs/komponen.md`.
- Backend menahan percobaan login beberapa menit setelah gagal (sekarang mengulang di setiap permintaan).

**B (El)**
- Peta: enam kapsul filter terpotong di tepi layar. Ringkas jadi satu tombol "Lapisan" dengan bottom sheet dan legenda, dan perkecil blok disclaimer di tab Peta menjadi satu baris bersumber.
- Pastikan zona MAGMA benar-benar tampil di peta saat lapisan WMS dipilih.
- Ikon aplikasi milik sendiri. Uji tampilan 320, 390, 768, dan 1280 px.

**C (Nopal)**
- C1: tangkapan layar dan rekaman data MAGMA asli, begitu token server aktif.
- C4: Kartu Siaga Desa. Lalu layar Tentang (sumber, lisensi, catatan AI, keterbatasan).
- Demonstrasi: dokumen bergambar di `docs/demo.md`, video bila sempat. Uji mode pesawat: data tersimpan harus berlabel "data lama" setelah 30 menit.
- Catatan data: sebagian teks MAGMA memang terpotong di sumbernya (misalnya berakhir "b*"). Aplikasi menampilkannya apa adanya.

## Aturan singkat
- Satu orang, satu cabang. Jangan commit langsung ke `main`.
- Hanya pemilik berkas yang menyunting berkas itu. Perlu perubahan di berkas orang lain: minta lewat chat atau jelaskan di PR.
- `git fetch && git merge origin/main` sebelum mulai dan sebelum buka PR.
- Jangan commit `backend/.env`, `backend/.cache/`, `pubspec.lock`.
- Teks MAGMA tampil apa adanya. Tidak ada kata "aman", prediksi, atau skor buatan sendiri.
