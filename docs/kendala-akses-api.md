# Untuk juri: mengapa data dari API bisa tidak tampil, dan apa yang aplikasi lakukan

Dokumen ini menjelaskan satu hal: **jika aplikasi Siaga Lokal tidak dapat mengambil data dari server (API) saat Anda mencobanya, apa penyebabnya, dan apa yang akan Anda lihat.** Aplikasi tidak dirancang untuk mati dalam keadaan itu.

## Ringkasan

| Pertanyaan | Jawaban singkat |
|---|---|
| Apakah aplikasi tetap bisa dibuka dan dicoba tanpa API? | **Ya.** Aplikasi menampilkan snapshot arsip bawaan, selalu dengan label **"DATA ARSIP (snapshot bawaan aplikasi, bukan data terkini)"**. |
| Apakah data arsip itu data asli? | Ya. Itu jawaban asli server kami (dari MAGMA, BMKG, Open-Meteo, OpenStreetMap) yang diambil sekali pada **13 Des 2026 sekitar pukul 21.00 WIB** dan tidak diubah isinya. |
| Apakah arsip pernah tampil sebagai data terkini? | **Tidak.** Setiap kartu menyebut sumber, waktu pengambilan, dan status arsip; Beranda juga menampilkan banner arsip. |
| Siapa yang memutuskan datanya "aman"? | Tidak ada. Aplikasi tidak menyimpulkan aman atau tidak aman; teks MAGMA tampil apa adanya. |

## Penyebab yang mungkin

### 1. Server MAGMA menolak permintaan dari server kami (terjadi pada 13 Des 2026)

- Server aplikasi kami (VPS) mulai menerima respons **HTTP 403 "Request Rejected"** dari `vsi.esdm.go.id`, host yang melayani **lapisan peta resmi MAGMA (WMS)**. Isi penolakannya menyebut adanya aktivitas yang dianggap mencurigakan pada perangkat atau jaringan.
- Akibatnya enam lapisan peta MAGMA (rawan gunung api, zona rekomendasi, rawan gempa bumi, rawan tsunami, potensi tsunami, kerentanan gerakan tanah) tidak termuat lewat server kami. Di jaringan perangkat tertentu, lapisan masih bisa dimuat langsung dari perangkat (jalur cadangan); di jaringan lain tetap gagal.
- Pada saat yang sama, **API data MAGMA dengan token kami tetap menjawab** (status gunung api, laporan, VONA).
- **Dugaan kami (belum terbukti):** permintaan ubin peta dari server kami terlalu rapat sehingga alamat IP server dianggap mencurigakan oleh sistem pengaman MAGMA. Kami tidak mencoba menembus pemblokiran itu.
- Tindakan kami: permintaan ke MAGMA dibatasi **paling cepat sekali per jam** per kunci data (termasuk ubin peta), menu lapisan memberi catatan "Server MAGMA belum menjawab dari jaringan ini", dan lapisan **InaRISK BNPB** (indeks bahaya dasar, berlabel terpisah) tetap tersedia sebagai pengganti.

### 2. Kredensial MAGMA tim berakhir sekitar 13 sampai 14 Des 2026

Akun API MAGMA yang diberikan kepada tim berlaku hanya sampai sekitar tanggal itu. Setelah berakhir, permintaan data MAGMA dari server kami akan ditolak. Server lalu memakai data tersimpan yang ditandai **"DATA LAMA"**, dan aplikasi memakai arsip bila tidak ada data tersimpan.

### 3. Server kami tidak terjangkau atau membatasi laju

- Server kami berjalan di satu VPS, di belakang Cloudflare. Bila VPS mati, kehabisan sumber daya, atau domain tidak dapat dijangkau dari jaringan Anda, aplikasi tidak mendapat jawaban.
- Cloudflare membatasi `/api/` sebesar **60 permintaan per 10 detik per alamat IP** (jawaban 429, pulih sendiri dalam beberapa detik). Banyak penguji dari satu jaringan yang sama bisa saling memicu batas ini.

## Apa yang akan Anda lihat

| Keadaan | Tampilan di aplikasi |
|---|---|
| Server menjawab normal | Data terkini, dengan sumber dan waktu pembaruan. |
| Server menjawab, tetapi MAGMA lama tidak memperbarui | Label **DATA LAMA** dan umur data. |
| Server tidak terjangkau (tanpa jaringan, waktu habis, 5xx, 429) | Banner **"DATA ARSIP, BUKAN DATA TERKINI"** di Beranda, dan label arsip di setiap kartu beserta waktu pengambilan snapshot. |
| Lapisan peta MAGMA tidak termuat | Pesan di legenda peta, dan catatan di menu lapisan; peta dasar dan lapisan InaRISK tetap bisa dipakai. |
| Tempat di luar enam lokasi contoh dan server mati | Pesan galat biasa. Aplikasi sengaja tidak memakai data tempat lain. |

## Isi dan batas arsip

- **Isi:** kejadian terbaru (letusan, VONA, gempa, gerakan tanah), status gunung api, gempa BMKG, dan untuk **enam lokasi contoh** (Cangkringan, Candipuro, Magelang, Malang, Karangasem, Bandung): risiko, cuaca, lingkaran bahaya gunung api, jarak ke gunung, titik kumpul. Ditambah laporan aktivitas 21 gunung di sekitar lokasi itu.
- **Jangkauan:** hanya enam lokasi contoh dan titik sampai 30 km dari salah satunya.
- **Tidak diarsipkan:** ubin peta (OpenStreetMap, MAGMA, InaRISK). Tanpa jaringan, peta dasar kosong.
- **Umur:** snapshot membeku pada 13 Des 2026; semakin lama dipakai, semakin lama umur data yang tertera di label.
- **Keamanan:** arsip tidak pernah menimpa data tersimpan yang lebih baru, tidak disimpan sebagai cache, dan tidak pernah memicu notifikasi.

## Cara memeriksa sendiri

1. Buka halaman `/api/health` di alamat situs kami. Jawaban 200 berarti server hidup.
2. Matikan jaringan perangkat lalu buka aplikasi: Anda akan melihat banner dan label arsip.
3. Cari tulisan "DATA ARSIP" di tampilan; bila ada, data itu berasal dari snapshot, bukan dari server.

Cara menyegarkan snapshot dan rincian teknis ada di README (bagian *Archive snapshot*) dan `scripts/capture-snapshot.mjs`.
