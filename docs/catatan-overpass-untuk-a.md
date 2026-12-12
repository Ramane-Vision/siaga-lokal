# Catatan untuk Arifin (A): titik kumpul di server belum tampil

Dicatat 13 Des 2026 sekitar 01.00 WIB oleh El (B). Hasil uji dari laptop B, bukan dari server.

## Ringkasan
Aplikasi di server sudah memuat layar titik kumpul. Yang gagal adalah **sumber datanya**: ketiga instance Overpass bawaan
sedang rusak. Perbaikannya berupa pengaturan di server, bukan perubahan kode.

## Yang terlihat di server (`https://70-153-8-41.sslip.io/api/safe-points`)
| Lokasi | Hasil |
|---|---|
| Magelang (-7.4797, 110.2177) | 200, **0 titik**. Wajar: tidak ada titik kumpul atau shelter bertag di OSM dalam 3 km |
| Jakarta (-6.2088, 106.8456) | 503 setelah sekitar 11 detik |
| Malang (-7.9797, 112.6304) | 503 setelah sekitar 1 detik |

## Penyebab (diuji dengan kueri yang sama seperti `OverpassClient.BuildQuery`)
| Instance | Hasil |
|---|---|
| `overpass-api.de` | 502 "at capacity, all query workers are busy", atau tidak menjawab (timeout) |
| `overpass.private.coffee` | **HTTP 200 tetapi HTML galat**: `runtime error: open64: No such file or directory /opt/osm/db//osm3s_osm_base`. Basis datanya rusak |
| `overpass.kumi.systems` | Sama dengan di atas (header `PC-Overpass-Worker`, instance yang sama) |

Kode kita sudah menolak HTML itu dan pindah ke instance berikutnya, jadi perilakunya benar. Masalahnya semua instance di daftar gagal.

## Pengganti yang berhasil
Kueri yang sama, dari laptop B:

| Instance | Magelang | Malang | Jakarta |
|---|---|---|---|
| `https://overpass.openstreetmap.fr/api/interpreter` | 200, 0 elemen, 1,4 dtk | 200, **35 elemen**, 1,4 dtk | 200, 5 elemen, 1,5 dtk |

Jangan dipakai:
- `overpass.osm.ch`: membalas 200 dengan 0 elemen di mana-mana karena hanya memuat data Swiss. Ini menghasilkan "tidak ada titik" yang **palsu**.
- `overpass.osm.jp`: tidak terjangkau dari jaringan B.
- `maps.mail.ru/osm/tools/overpass`: lambat (8 detik sampai timeout).

## Yang perlu dilakukan
1. Di server, atur `OVERPASS_URL` (sudah diteruskan oleh `docker-compose.yml`, daftar dipisah koma dan dicoba berurutan):
   ```
   OVERPASS_URL=https://overpass.openstreetmap.fr/api/interpreter,https://overpass-api.de/api/interpreter
   ```
   Lalu `docker compose up -d safepoints`. Jangan `docker compose down -v` (cache token MAGMA ikut terhapus).
2. Usul kode (berkas milik A, `safepoints/SafePoints.Api/Options.cs`): jadikan `overpass.openstreetmap.fr` instance pertama
   pada `DefaultOverpassUrls`, supaya bawaan ikut sehat.
3. Simpanan disk dan pemanasan lokasi demo yang di-revert di #15 tetap berguna: instance publik bisa jatuh lagi saat demo.
   Setidaknya panaskan Malang dan satu kota lain yang punya data.
4. Bangun ulang web dari `main` terbaru dan sebarkan ulang. Build di server (27 menit setelah tengah malam) belum memuat
   PR #20, #23, #24, #25: label jalan kaki, tombol lapisan peta, gerak halus, bahan demo.

## Cara memeriksa setelah perbaikan
```bash
curl -s "https://70-153-8-41.sslip.io/api/safe-points?lat=-7.9797&lng=112.6304" | head -c 600
```
Harapan: HTTP 200 dan `points` berisi beberapa titik (Malang punya kandidat di OSM). Magelang tetap `points: []`, dan itu benar.

## Catatan data
- Titik kumpul di OSM Indonesia jarang dipetakan. Untuk demo, pilih lokasi yang terbukti punya titik (Malang), jangan Magelang.
- `route.profile` hanya `foot` bila `OSRM_BASE_URL` memakai profil kaki. Aplikasi menulis "jalan kaki" hanya untuk itu.
