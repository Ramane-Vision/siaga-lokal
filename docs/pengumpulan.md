# Bahan pengumpulan dan letaknya

Panitia mengizinkan semua bahan digabung di folder source code, dengan petunjuk letak di README.
Tabel ini adalah petunjuknya. Kolom "Status" ditulis apa adanya: yang belum ada tertulis belum ada.

| Bahan (butir peraturan) | Letak | Status |
|---|---|---|
| Kode sumber lengkap | repositori ini | ada |
| Contoh variabel lingkungan tanpa rahasia | [`.env.example`](../.env.example) | ada |
| Dokumentasi singkat (nama, deskripsi, fitur, pemanfaatan API, teknologi, cara instalasi) | [`README.md`](../README.md) | ada, dengan ringkasan untuk juri dalam bahasa Indonesia (diperbarui 13 Des 2026) |
| Aplikasi yang bisa dijalankan | lihat "Alamat aplikasi" di bawah | https://siagalokal.dev (alamat sslip.io lama tetap hidup) |
| Demonstrasi (video, dokumen, atau tutorial interaktif; aturan 6.4) | [Video di YouTube](https://youtu.be/iFwTQKyPy2A) dan [`docs/demo.md`](demo.md) | video demo berbahasa Indonesia 3 menit 50 detik (13 Des 2026), salinannya ada di [rilis terbaru](https://github.com/Ramane-Vision/siaga-lokal/releases/latest) bersama APK Android arm64; dokumen bergambar ada di `docs/demo.md` |
| Daftar komponen dan dependensi (nama, versi, sumber, lisensi) | [`docs/komponen.md`](komponen.md) | ada, lengkap: layanan C#, 94 paket Flutter (`pubspec.lock`), paket produksi backend Node, font, dan layanan luar. 13 paket Flutter ditandai lisensinya belum terverifikasi |
| Pemindaian kerentanan dependensi | [`docs/audit/npm-audit-backend.txt`](audit/npm-audit-backend.txt) | ada: `npm audit` backend dan pemindaian OSV untuk paket Flutter dan Node ([`pemindaian-osv-flutter-dan-node.txt`](audit/pemindaian-osv-flutter-dan-node.txt)) |
| Daftar asisten AI dan kegunaannya | [`docs/penggunaan-ai.md`](penggunaan-ai.md) | ada bagian Nopal (Claude Code, Claude, Antigravity, Gemini, Stitch) dan Arifin; bagian El belum diisi |
| Surat pernyataan pengalihan hak ekonomi (ditandatangani semua anggota) | disimpan di luar repositori (memuat tanda tangan dan NIM) | PDF siap dengan tanda tangan 3 anggota (13 Des 2026). Panitia menyatakan di grup WhatsApp peserta (13 Des 2026, sekitar 19.10) bahwa surat ini tidak menjadi syarat karena mengikuti kompetisi dianggap setuju, dan boleh dimasukkan ke repositori. Formulir tidak memiliki kolom unggah. Tidak dimasukkan ke repositori publik karena memuat tanda tangan dan NIM |

## Alamat aplikasi

Alamat utama: `https://siagalokal.dev` (domain .dev dari GitHub Student Pack, didaftarkan 13 Des 2026; DNS A ke server, Caddy HTTPS otomatis). Alamat lama `https://70-153-8-41.sslip.io` tetap dilayani server yang sama. Token MAGMA berakhir sekitar 13 sampai 14 Des 2026, sesudahnya data bisa berupa cache berlabel "data lama".

## Hasil pemindaian kerentanan

- Dependensi produksi backend: **0 temuan**.
- Seluruh dependensi (termasuk alat uji): 6 temuan, semuanya turunan `vitest` (vitest, vite, vite-node, esbuild, tinypool, @vitest/mocker).
  Paket ini hanya dipakai saat menjalankan tes. Image Docker produksi memasang dengan `npm ci --omit=dev`, jadi tidak ikut terbawa.
  Perbaikannya butuh peningkatan versi mayor vitest (`npm audit fix --force`) dan belum dikerjakan.
- Paket Flutter (`app/pubspec.lock`): dipindai lewat OSV (API publik osv.dev) 13 Des 2026, tidak ada temuan untuk 90 paket pub.dev. Cakupan OSV untuk ekosistem Pub lebih tipis dari npm, jadi ini bukan jaminan bersih. Rincian di `docs/audit/pemindaian-osv-flutter-dan-node.txt`.
- Lisensi proyek: MIT (berkas `LICENSE`).
