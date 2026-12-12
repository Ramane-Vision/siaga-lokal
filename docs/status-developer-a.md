# Status Developer A (Arifin)

Dicatat 13 Des 2026 sekitar 00.00 WIB, terhadap `main` di `ed78ee3`.

## Sudah
| Item | Keterangan |
|---|---|
| A1: layanan C# `GET /safe-points` | Di `main` (#10) |
| `route.profile` (catatan untuk A di #9) | Di `main` (#10) |
| Dockerfile dan blok `safepoints` di `docker-compose.yml` | Di `main` (#10) |
| A3: deploy VPS dengan HTTPS | https://70-153-8-41.sslip.io |
| Data MAGMA di server | Zona, status gunung api, dan kejadian terbaru tampil |
| Pengamanan server | Firewall, fail2ban, HSTS, port backend tidak dipublikasikan |

## Belum
| Item | Keadaan | Langkah |
|---|---|---|
| A2: `docs/komponen.md` | Ikut ter-revert (#15) | Menunggu jawaban di #15 |
| Simpanan disk titik kumpul, `fetched_at`/`stale`, batas total waktu Overpass | Ter-revert (#15) | Menunggu jawaban di #15 |
| A5: `ETag` dan `Cache-Control` | Ter-revert (#15) | Menunggu jawaban di #15 |
| Simpanan rute OSRM di disk | Belum di-push | Menunggu jawaban di #15 |
| `/api/safe-points` menampilkan data di server | 503, instance Overpass publik gagal | Dicoba lagi saat Overpass pulih |
| A4: putusan cadangan | Belum diputuskan | Paling lambat **13 Des 12.00 WIB** |
| Job tes .NET di CI | `.github/workflows/ci.yml` milik B | Perlu persetujuan B |

## Yang perlu diketahui tim
- **VPS berbeda dari `main`:** server masih menjalankan kode yang di-revert di #15.
- **Kredensial MAGMA:** secret key berlaku sampai 13 Des 07.00 WIB. Server memakai token login yang berlaku sampai 14 Des 07.00 WIB.
  Jangan jalankan `docker compose down -v` di server, karena cache token ikut terhapus. Belum dipastikan apakah MAGMA
  tetap menerima token itu setelah secret key habis, jadi periksa lagi setelah 07.00 WIB.
- **UI titik kumpul (B5):** `/api/safe-points` saat ini sering 503, dan `points: []` juga wajar karena tag titik kumpul
  jarang dipetakan di OpenStreetMap Indonesia.

## Usul untuk A4
Titik kumpul tetap di C#. Memindahkannya ke Node tetap bergantung pada Overpass yang sama. Yang mengurangi risiko adalah
simpanan disk dan pemanasan lokasi demo, yaitu bagian yang di-revert.
