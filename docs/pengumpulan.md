# Bahan pengumpulan dan letaknya

Panitia mengizinkan semua bahan digabung di folder source code, dengan petunjuk letak di README.
Tabel ini adalah petunjuknya. Kolom "Status" ditulis apa adanya: yang belum ada tertulis belum ada.

| Bahan (butir peraturan) | Letak | Status |
|---|---|---|
| Kode sumber lengkap | repositori ini | ada |
| Contoh variabel lingkungan tanpa rahasia | [`.env.example`](../.env.example) | ada |
| Dokumentasi singkat (nama, deskripsi, fitur, pemanfaatan API, teknologi, cara instalasi) | [`README.md`](../README.md) | ada, perlu disegarkan setelah fitur terakhir (belum memuat tema baru, peta topografi, PDF kartu) |
| Aplikasi yang bisa dijalankan | lihat "Alamat aplikasi" di bawah | server hidup di https://70-153-8-41.sslip.io; alamat akhir menunggu keputusan tim |
| Demonstrasi (video, dokumen, atau tutorial interaktif; aturan 6.4) | [`docs/demo.md`](demo.md) | dokumen bergambar ada (tangkapan layar data asli); video belum ada |
| Daftar komponen dan dependensi (nama, versi, sumber, lisensi) | [`docs/komponen.md`](komponen.md) | ada untuk layanan C#, paket dan font yang ditambah Nopal; daftar lengkap paket Flutter lain dan lisensi font Inter belum |
| Pemindaian kerentanan dependensi | [`docs/audit/npm-audit-backend.txt`](audit/npm-audit-backend.txt) | ada untuk backend; paket Flutter belum dipindai |
| Daftar asisten AI dan kegunaannya | [`docs/penggunaan-ai.md`](penggunaan-ai.md) | ada bagian Nopal (Claude Code, Claude, Antigravity, Gemini); bagian Arifin dan El belum |
| Surat pernyataan pengalihan hak ekonomi (ditandatangani semua anggota) | belum ada | belum ada; perlu tanda tangan 3 anggota |

## Alamat aplikasi

Server publik: `https://70-153-8-41.sslip.io` (Caddy, HTTPS). Belum dinyatakan final; isi alamat akhirnya di sini dan di formulir. Token MAGMA berakhir sekitar 13 sampai 14 Des 2026, sesudahnya data bisa berupa cache berlabel "data lama".

## Hasil pemindaian kerentanan

- Dependensi produksi backend: **0 temuan**.
- Seluruh dependensi (termasuk alat uji): 6 temuan, semuanya turunan `vitest` (vitest, vite, vite-node, esbuild, tinypool, @vitest/mocker).
  Paket ini hanya dipakai saat menjalankan tes. Image Docker produksi memasang dengan `npm ci --omit=dev`, jadi tidak ikut terbawa.
  Perbaikannya butuh peningkatan versi mayor vitest (`npm audit fix --force`) dan belum dikerjakan.
- Paket Flutter (`app/pubspec.lock`): belum ada pemindai otomatis yang kami jalankan. Tidak ada klaim "bersih".
