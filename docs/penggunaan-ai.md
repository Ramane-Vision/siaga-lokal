# Penggunaan asisten AI

Draf. Setiap anggota melengkapi bagiannya sendiri sebelum dikumpulkan.

Prinsip: keluaran AI ditinjau dan diuji anggota tim sebelum digabung. Teks resmi MAGMA tidak dibuat atau diubah oleh AI.
Aplikasi sendiri tidak memanggil model AI apa pun saat dijalankan.

| Alat | Dipakai untuk | Oleh |
|---|---|---|
| Claude Code (Anthropic) | membantu menulis dan meninjau kode aplikasi dan backend, menulis tes, menyusun dokumen (termasuk README, daftar komponen, dan pemindaian kerentanan), menerapkan desain Stitch | Nopal |
| Claude (percakapan, Anthropic) | memilah ide aplikasi dan membaca peraturan, 9 Des 2026 | Nopal |
| Antigravity CLI | brainstorming fitur dan perbaikan tampilan; keluarannya hanya jadi bahan diskusi | Nopal |
| Gemini | saran gaya visual (palet, ikon, tipografi) dan analisis dokumen; kode disesuaikan dan diuji sendiri, tidak ditempel apa adanya | Nopal |
| Google Stitch | membuat rancangan antarmuka (layar, tata letak, warna) yang kami jadikan acuan desain; rancangan diterapkan ulang dan disesuaikan di Flutter, bukan diekspor sebagai kode | Nopal |
| edge-tts (Python) | membuat suara narasi video demo (versi pertama bahasa Inggris, versi akhir bahasa Indonesia); teks narasi dikirim ke layanan teks-ke-suara Microsoft Edge (layanan pihak ketiga, tidak ada di aplikasi), disetujui anggota tim sebelum dipakai | Nopal |
| Claude Code | menyusun naskah, karakter ilustrasi, dan animasi video demo (Remotion) dari tangkapan layar aplikasi asli | Nopal |
| Claude Code (Anthropic) | membantu menulis kode dan tes untuk bagian backend, layanan titik aman, dan deploy (rincian di bawah) | Arifin |
| (El: lengkapi) | | El |

Catatan: model apa pun yang dipakai alat di atas adalah layanan komersial. Karena tidak ada di runtime aplikasi, tidak ada
komponen AI proprietary yang harus diganti dengan alternatif open source untuk menjalankan aplikasi.

## Rincian bagian Arifin (Claude Code)

Dipakai untuk menulis dan menguji kode, lalu hasilnya dijalankan dan diperiksa Arifin di emulator, di browser, dan di server.

- **Layanan titik aman (C#, ASP.NET Core 8):** kueri Overpass, rute OSRM, cek zona lewat backend, cache, dan tesnya.
- **Backend (Node, TypeScript):** gempa BMKG, cuaca Open-Meteo, lingkaran bahaya gunung api (`/api/geofence`), penahan login MAGMA yang gagal, dan tesnya.
- **Aplikasi (Flutter):** notifikasi lokal, grafik, animasi cuaca, tampilan lingkaran bahaya di peta dan Beranda, dan tesnya.
- **Deploy:** Docker Compose, Caddy (HTTPS, HSTS), pengaturan server, dan skrip pembaruan server.
- **Pengujian:** tes keamanan dasar server dan uji layar di emulator Android.
- **Dokumen:** catatan komponen dan lisensi layanan titik aman, README, dan bagian ini.
- **Ikon aplikasi:** rancangan dan berkas ikon dibuat dengan bantuan Claude Code.

Yang tidak dibuat AI: teks resmi MAGMA (ditampilkan apa adanya dari sumbernya). Kredensial MAGMA dimasukkan Arifin sendiri ke server dan tidak ada di repositori.

