# Rencana perbaikan Siaga Lokal

Mockup ada di [`img/`](../img): `01-beranda`, `02-titik-kumpul`, `03-offline` (layar HP) dan
`04-web-desktop` (build web). Semua angka dan nama di mockup adalah **data contoh**.

## Arah
Satu pembeda: **tetap berguna ketika sinyal hilang, dan selalu jujur soal umur data.**
Inti keselamatan tetap deterministik. Tidak ada LLM di jalur "apa bahaya di sini".

## Batas yang tidak boleh dilanggar (dari peraturan lomba)
- Teks zona MAGMA tampil apa adanya. Tidak ada klaim "aman", "disarankan", prediksi, atau skor buatan sendiri.
- Hanya endpoint MAGMA yang terdokumentasi. Akses MAGMA tetap lewat backend Node.
- Tanpa logo PVMBG/ESDM/Badan Geologi. Atribusi OSM wajib di UI.
- Konsekuensi: **ditunda/dicoret** dari ide awal: dispersi abu dari data angin, estimasi waktu evakuasi buatan sendiri,
  penilaian kerentanan rumah tangga. Semuanya berupa tafsiran di luar data resmi. Estimasi jalan kaki hanya
  boleh memakai durasi dari OSRM dan diberi label sumbernya.

## Fitur yang ditambah (urut prioritas)
| # | Fitur | Perubahan utama | Catatan risiko |
|---|---|---|---|
| 1 | Umur data di mana-mana | `Envelope.meta` sudah ada; tampilkan stempel umur di tiap kartu, ubah pita status jadi pita offline (layar 03) | murah, mulai dari sini |
| 2 | Cache offline zona + titik kumpul | `LocalStore` simpan `RiskData` dan respons `/api/safe-points` per lokasi tersimpan; muat dulu dari cache, segarkan di latar | batas jumlah tempat sudah ada (`maxPlaces`) |
| 3 | Layar Titik Kumpul | halaman baru + `SafePointsRepository`; peta dengan rute (`geometry` urutan `[lat,lng]`), daftar, zona per titik. Titik tanpa zona ditulis "tidak tercatat", bukan "aman" (layar 02) | rute `null` harus ditangani (garis lurus) |
| 4 | Kartu Siaga Desa | satu halaman cetak/PDF + QR berisi tautan `geo:` ke titik kumpul 1; tombol bagikan lewat intent `sms:`/share bawaan | tanpa server baru, tanpa akun |
| 5 | Peta offline wilayah | paket peta tersimpan per lokasi | **jangan** mengunduh massal dari `tile.openstreetmap.org` (melanggar kebijakan tile). Pakai ekstrak OSM sendiri (PMTiles) atau lewati dan simpan hanya rute + tampilan statis |
| 6 | Kejadian terbaru | pakai `/api/latest` yang sudah ada (gempa, gerakan tanah, VONA); tiap sumber boleh kosong | perlu sinyal, tandai begitu di mode offline |

Backend: tambahkan `Cache-Control`/`ETag` pada `/api/risk` dan `/api/safe-points` agar klien bisa revalidasi murah,
ukur ukuran payload, dan catat angkanya untuk presentasi (uji di jaringan 2G tertahan).

## Perubahan gaya UI (mengikuti `WEB-DESIGN.pdf`)
Ciri referensi yang dipakai: latar putih, tipografi sans tebal dengan tracking sangat rapat untuk judul, label kecil
kapital berjarak lebar, kolom dipisah garis 1 px (bukan kartu berbayang), tautan biru berhuruf kapital dengan panah,
satu kartu bersudut besar untuk ajakan, gambar abu-abu monokrom. Aksen warna hanya titik kecil.

| Berkas | Dari | Ke |
|---|---|---|
| `ui/theme.dart` | `kYellow`/`kPaper`, judul miring `w900` | token baru: `kInk #0B0B0C`, `kMuted #6B6F76`, `kLine #E3E3E6`, `kBlue #1B6FD1` (tautan), `kTeal #0E8A7D` (eyebrow), `kAlert #D9481C` (zona saja). Hapus `displayStyle` miring |
| Font | bawaan Material | bundel Inter (OFL) di `assets/fonts`, **jangan** `google_fonts` (butuh jaringan, merusak offline). Judul `w700`, `letterSpacing -0.05em`, `height 0.95` |
| `risk_card.dart`, `guidance_card.dart`, `map_card.dart` | kartu `Card` rounded 20 + border | sel berpembatas `border-top` 1 px; kartu bersudut besar hanya untuk Kartu Siaga Desa |
| `status_banner.dart` | banner berwarna | pita hitam tipis (offline) atau titik hijau + stempel kapital (online) |
| `app_header.dart` | header kuning | bar putih, logo perisai + `SIAGA LOKAL`, pemilih lokasi di kanan |
| `landscape.dart` | ilustrasi bawah | hapus; ganti diagram cincin zona (SVG/`CustomPainter`) di hero |
| Tombol | `FilledButton` kuning | pil hitam (aksi utama), pil garis (sekunder), `StadiumBorder` sudah dipakai |

Catatan diagram cincin di mockup: label `KRB I/II/III` dan titik berwarna adalah ilustrasi. Di aplikasi, diagram hanya
boleh menandai zona yang benar-benar dikembalikan MAGMA untuk titik pengguna, tanpa menggambar jarak sendiri.

## Urutan kerja
1. Token tema + font + hero baru (halaman beranda). Tes widget `home_page_test.dart` diperbarui.
2. Cache offline + stempel umur (`LocalStore`, `RiskController`, tes logika).
3. Layar Titik Kumpul.
4. Kartu Siaga Desa (PDF + QR + bagikan).
5. Bila waktu ada: peta offline, kejadian terbaru, `ETag` di backend.

## Bahan presentasi
Demo mode pesawat, angka ukuran payload dan waktu muat di perangkat murah, satu kutipan dari pengguna nyata
(BPBD/kepala desa), slide "keterbatasan yang kami sadari".
