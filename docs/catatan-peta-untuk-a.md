# Catatan untuk Arifin (A): lapisan peta kosong

Dicatat 13 Des 2026 sekitar 22.05 WIB oleh El (B). Hasil uji dari laptop B terhadap server yang sedang berjalan.

## Ringkasan
- **Lapisan InaRISK sehat.** Server mengembalikan gambar berisi data. Yang tampak "kosong" di InaRISK gunung api memang
  jarang ada isinya (hanya di sekitar gunung api). Perbaikannya ada di aplikasi (PR ini).
- **Lapisan MAGMA (zona rekomendasi, kerentanan gerakan tanah, prakiraan bulan ini, rawan gunung api) tidak tampil.**
  `/api/map-layer/wms` menjawab 502 "Lapisan peta MAGMA belum tersedia" untuk semua lapisan, sedangkan legenda (`GetLegendGraphic`)
  tetap 200. Artinya `vsi.esdm.go.id` terjangkau dari VPS, tetapi `GetMap` ditolak atau tidak mengembalikan PNG.

## Hasil uji
| Uji | Hasil |
|---|---|
| `GET /api/map-layer/wms` GetMap, 4 lapisan (`KRB_GA_2023_KSP`, `ga_rek`, `zkgt_indonesia`, `prakiraan_2026_12`), ubin Merapi | 502 untuk semuanya |
| `GET /api/map-layer/wms` GetLegendGraphic `ga_rek` | 200 `image/png` |
| `GET /api/inarisk/tile` tanah longsor, z9 | 200: Merapi 51 KB, Malang 107 KB, Padang 35 KB, Ambon 29 KB, laut 886 B (kosong) |
| `GET /api/inarisk/tile` gunung api, z9 | 200: Merapi 3 KB, Malang 4 KB, Jakarta/Padang/Ambon/laut 886 B (kosong) |

Ubin kosong berukuran sekitar 886 B. Gunung api memang hanya berisi di sekitar gunung.

## Jangan ubah
Ada saran mengganti InaRISK gunung api ke ImageServer. **Jangan.** `layer_bahaya_letusan_gunungapi` ada sebagai MapServer
dan ImageServer. MapServer menjawab 0,4 detik dengan gambar. ImageServer tidak menjawab dalam 40 detik. Kode sekarang benar.

## Yang perlu dikerjakan
1. **Uji sekali dari VPS** dan catat statusnya (satu permintaan saja, jangan diulang rapat):
   ```bash
   curl -s -m 20 -o /dev/null -w "HTTP %{http_code} %{content_type}\n" \
     "https://vsi.esdm.go.id/data/api/public/geohazard/map-layer/wms?service=WMS&version=1.1.1&request=GetMap&layers=pmbgi:ga_rek&styles=&format=image/png&transparent=true&srs=EPSG:3857&width=256&height=256&bbox=12257000,-880000,12335000,-800000"
   ```
   Bila 403 "Request Rejected": hentikan permintaan ke MAGMA beberapa saat dan jangan mencoba menembusnya.
2. **Log sudah lebih jelas** (PR ini): baris `MAGMA WMS image request failed` kini memuat nama lapisan dan jenis permintaan,
   di samping status dari MAGMA. Periksa dengan `docker compose logs backend | grep "MAGMA WMS"`.
3. **Kirim surat ke panitia** (`docs/surat-ke-panitia-wms.md`): minta alamat VPS diizinkan dan konfirmasi lapisan prakiraan bulan ini.
4. **Pemanasan ubin untuk demo** (usul, berkas milik A): selagi MAGMA menjawab, ambil ubin untuk Merapi, Malang, dan Magelang
   (zoom 8 sampai 11, sekitar 30 ubin per lapisan) dengan jarak minimal 3 detik antar permintaan, simpan ke disk seperti
   `inarisk_tile.ts`, dan berhenti pada kegagalan pertama. Ubin tersimpan harus diberi label di aplikasi ("Lapisan tersimpan,
   diambil pukul ..."); untuk itu sertakan header waktu ambil pada jawaban.
5. Setelah PR ini digabung, bangun ulang dan sebarkan web dari `main`.
