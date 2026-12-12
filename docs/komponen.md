# Komponen pihak ketiga layanan titik aman

Semua komponen di bawah open source. Dicatat 12 Des 2026 (SDK .NET 8.0.428).

## Layanan (`safepoints/SafePoints.Api`)
**Tidak ada paket NuGet pihak ketiga.** Hanya kerangka ASP.NET Core 8 dari .NET SDK (MIT) dan pustaka standar.

| Komponen | Versi | Lisensi | Dipakai untuk |
|---|---|---|---|
| ASP.NET Core / .NET runtime | 8.0 | MIT | Kerangka layanan (image `mcr.microsoft.com/dotnet/aspnet:8.0`) |
| .NET SDK | 8.0 | MIT | Build (image `mcr.microsoft.com/dotnet/sdk:8.0`, hanya saat build) |

## Tes (`safepoints/SafePoints.Tests`, tidak ikut ke image)
| Paket | Versi | Lisensi |
|---|---|---|
| xunit | 2.5.3 | Apache-2.0 |
| xunit.runner.visualstudio | 2.5.3 | Apache-2.0 |
| Microsoft.NET.Test.Sdk | 17.11.2 | MIT |
| Microsoft.AspNetCore.Mvc.Testing | 8.0.34 | MIT |
| coverlet.collector | 6.0.0 | MIT |
| System.Net.Http | 4.3.4 | MIT |
| System.Text.RegularExpressions | 4.3.1 | MIT |

`System.Net.Http` dan `System.Text.RegularExpressions` ditetapkan eksplisit ke versi di atas karena versi 4.3.0 bawaan
template membawa kerentanan tingkat tinggi (GHSA-7jgj-8wvc-jh57, GHSA-cmhx-cq75-c4mj).

## Pemeriksaan kerentanan
```
cd safepoints
dotnet list SafePoints.Api package --vulnerable --include-transitive    # bersih
dotnet list SafePoints.Tests package --vulnerable --include-transitive  # bersih
```
Tanpa .NET di laptop: jalankan perintah yang sama di dalam `mcr.microsoft.com/dotnet/sdk:8.0`.

## Layanan dan data luar
| Layanan | Lisensi data / perangkat lunak | Catatan pemakaian |
|---|---|---|
| OpenStreetMap (data) | ODbL 1.0 | Atribusi wajib: `© OpenStreetMap contributors (ODbL)` di respons dan UI |
| Overpass API | AGPL-3.0 (perangkat lunak) | Instance publik, bukan jaminan layanan. Satu kueri per permintaan, `User-Agent` jelas, cache 24 jam. Daftar instance dapat diganti lewat `OVERPASS_URL` |
| OSRM | BSD-2-Clause (perangkat lunak) | Bawaan: instance profil kaki milik FOSSGIS (`routing.openstreetmap.de/routed-foot`). Maksimal 1 permintaan/detik, timeout 8 detik. Produksi sebaiknya memakai instance sendiri (`OSRM_BASE_URL`) |
| MAGMA Indonesia (PVMBG) | Sesuai ketentuan lomba | Hanya lewat backend Node (`/api/risk`), tidak dipanggil langsung oleh layanan ini |

## Aplikasi Flutter (`app/`): paket yang ditambah Nopal
Lisensi dibaca dari berkas LICENSE tiap paket di cache pub, 13 Des 2026. Daftar lengkap paket lain belum disusun.

| Paket | Versi | Lisensi | Dipakai untuk |
|---|---|---|---|
| qr_flutter | 4.1.0 | BSD-3-Clause | Kode QR `geo:` di Kartu Siaga Desa |
| share_plus | 13.3.1 | BSD-3-Clause (teks LICENSE paket) | Bagikan ringkasan kartu |
| printing | 5.14.3 | Apache-2.0 | Cetak atau simpan PDF kartu |
| pdf | 3.12.0 | Apache-2.0 | Membuat PDF kartu |

| lucide_icons_flutter | 4.0.5 | MIT (paket); ikon Lucide berlisensi ISC, lihat LICENSE paket | Ikon navigasi, bahaya, kontrol peta, tombol kartu |
| Plus Jakarta Sans (font, berkas `assets/fonts/PlusJakartaSans-Variable.ttf`) | variabel, dari repo google/fonts | SIL OFL 1.1 (teks di `assets/fonts/OFL-PlusJakartaSans.txt`) | Judul besar |
| Inter (font) | berkas di `assets/fonts` | SIL OFL 1.1 (belum ada berkas lisensi di repo; perlu ditambahkan) | Teks isi |

`image` dipatok 4.7.2 lewat `dependency_overrides` karena 4.11 tidak kompatibel dengan Dart bawaan Flutter 3.38.9.

## Peta dasar tambahan
| Layanan | Lisensi data | Catatan pemakaian |
|---|---|---|
| OpenTopoMap | CC-BY-SA 3.0 (peta), data OSM ODbL dan SRTM | Atribusi tampil di peta. Server dikelola sukarelawan dengan batas pemakaian; cukup untuk demo, produksi perlu server ubin sendiri |

| BMKG Data Terbuka | Sesuai ketentuan BMKG, wajib mencantumkan sumber | Gempa terbaru dan dirasakan, lewat backend Node (cache 2 menit). Matikan dengan `ENABLE_BMKG=false` |
| Open-Meteo | Data CC BY 4.0, gratis untuk nonkomersial | Prakiraan hujan dan angin, lewat backend Node (cache 30 menit, koordinat dibulatkan ~1 km). Matikan dengan `ENABLE_OPENMETEO=false` |

## Paket aplikasi untuk notifikasi
| Paket | Versi | Lisensi |
|---|---|---|
| flutter_local_notifications | 22.3.3 | BSD-3-Clause |
| workmanager | 0.10.10 | MIT |
| com.android.tools:desugar_jdk_libs | 2.1.4 | GPL-2.0 dengan Classpath Exception |
