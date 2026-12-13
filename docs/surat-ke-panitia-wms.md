# Pesan untuk panitia MAGMA API Hackathon 2026: akses gambar peta (WMS)

Draf. Isi nama tim dan kontak sebelum dikirim. Kirim lewat kanal resmi panitia.

---

**Perihal: Permintaan peta (GetMap) WMS publik ditolak dari server kami**

Kepada panitia MAGMA API Hackathon 2026,

Kami tim Siaga Lokal ([isi nama tim dan kontak]). Aplikasi kami menampilkan lapisan peta resmi MAGMA lewat WMS publik
(`vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms`), hanya lapisan berawalan `pmbgi:`, tanpa `GetCapabilities`.

**Yang kami amati sejak 13 Des 2026**
1. `GetLegendGraphic` dari server kami berhasil (HTTP 200, gambar PNG).
2. `GetMap` dari server kami (alamat `70.153.8.41`) tidak menghasilkan gambar. Pada pemeriksaan awal tercatat HTTP 403
   "Request Rejected"; pemeriksaan lain menunjukkan jawaban sempat berhasil lalu gagal lagi. Pada pemeriksaan ulang malam 13 Des 2026
   (sekitar 21.30 sampai 22.30 WIB) dari server yang sama, `GetMap` dan halaman utama `vsi.esdm.go.id` masih HTTP 403, sedangkan
   `magma.esdm.go.id` dan API data MAGMA dengan token tetap menjawab 200.
3. `GetMap` dari peramban (permintaan berheader `Origin`) juga ditolak 403, sehingga web tidak bisa memuat ubin langsung.

Contoh permintaan (ubin Merapi, lapisan zona rekomendasi):
```
GET /data/api/public/geohazard/map-layer/wms?service=WMS&version=1.1.1&request=GetMap&layers=pmbgi:ga_rek&styles=&format=image/png&transparent=true&srs=EPSG:3857&width=256&height=256&bbox=12257000,-880000,12335000,-800000
```

**Pertanyaan**
1. Apakah `GetMap` boleh diambil dari server (bukan hanya dari perangkat pengguna)? Bila ada daftar izin, mohon alamat `70.153.8.41` diizinkan.
2. Apakah permintaan dari peramban (dengan header `Origin`) memang tidak diizinkan, atau perlu pengaturan CORS? Domain kami: `https://siagalokal.dev` (alamat lama `https://70-153-8-41.sslip.io` masih hidup).
3. Adakah batas laju yang disarankan? Saat ini kami mengambil satu permintaan per ubin, menyimpan hasilnya satu jam, dan membatasi paling banyak 4 permintaan ubin ke server MAGMA sekaligus.
4. Apakah lapisan prakiraan gerakan tanah bulan ini (`pmbgi:prakiraan_2026_12`) sudah terbit, dan apa format namanya?

Kami tidak mencoba menembus pemblokiran. Bila akses tidak dapat dibuka, aplikasi kami memberi tahu pengguna bahwa lapisan belum dapat dimuat
dan memakai lapisan InaRISK BNPB sebagai pengganti yang diberi label terpisah.

Terima kasih.
