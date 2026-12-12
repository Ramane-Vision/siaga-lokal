# Bahan pengumpulan dan letaknya

Panitia mengizinkan semua bahan digabung di folder source code, dengan petunjuk letak di README.
Tabel ini adalah petunjuknya. Kolom "Status" ditulis apa adanya: yang belum ada tertulis belum ada.

| Bahan (butir peraturan) | Letak | Status |
|---|---|---|
| Kode sumber lengkap | repositori ini | ada |
| Contoh variabel lingkungan tanpa rahasia | [`.env.example`](../.env.example) | ada |
| Dokumentasi singkat (nama, deskripsi, fitur, pemanfaatan API, teknologi, cara instalasi) | [`README.md`](../README.md) | ada, perlu disegarkan setelah fitur terakhir |
| Aplikasi yang bisa dijalankan | lihat "Alamat aplikasi" di bawah | menunggu deploy server |
| Demonstrasi (video, dokumen, atau tutorial interaktif; aturan 6.4) | [`docs/demo.md`](demo.md) | belum ada |
| Daftar komponen dan dependensi (nama, versi, sumber, lisensi) | `docs/komponen.md` | belum ada (dikerjakan Arifin, tugas A2) |
| Pemindaian kerentanan dependensi | [`docs/audit/npm-audit-backend.txt`](audit/npm-audit-backend.txt) | ada untuk backend; paket Flutter belum dipindai |
| Daftar asisten AI dan kegunaannya | [`docs/penggunaan-ai.md`](penggunaan-ai.md) | draf, perlu dilengkapi semua anggota |
| Surat pernyataan pengalihan hak ekonomi (ditandatangani semua anggota) | belum ada | belum ada; perlu tanda tangan 3 anggota |

## Alamat aplikasi

Belum final. Server publik dengan HTTPS sedang disiapkan Arifin. Isi alamat akhirnya di sini dan di formulir.

## Hasil pemindaian kerentanan

- Dependensi produksi backend: **0 temuan**.
- Seluruh dependensi (termasuk alat uji): 6 temuan, semuanya turunan `vitest` (vitest, vite, vite-node, esbuild, tinypool, @vitest/mocker).
  Paket ini hanya dipakai saat menjalankan tes. Image Docker produksi memasang dengan `npm ci --omit=dev`, jadi tidak ikut terbawa.
  Perbaikannya butuh peningkatan versi mayor vitest (`npm audit fix --force`) dan belum dikerjakan.
- Paket Flutter (`app/pubspec.lock`): belum ada pemindai otomatis yang kami jalankan. Tidak ada klaim "bersih".
