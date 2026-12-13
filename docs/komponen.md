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
Lisensi dibaca dari berkas LICENSE tiap paket di cache pub, 13 Des 2026. Daftar lengkap semua paket ada di bagian akhir berkas ini.

| Paket | Versi | Lisensi | Dipakai untuk |
|---|---|---|---|
| qr_flutter | 4.1.0 | BSD-3-Clause | Kode QR `geo:` di Kartu Siaga Warga |
| share_plus | 13.3.1 | BSD-3-Clause (teks LICENSE paket) | Bagikan ringkasan kartu |
| printing | 5.14.3 | Apache-2.0 | Cetak atau simpan PDF kartu |
| pdf | 3.12.0 | Apache-2.0 | Membuat PDF kartu |

| lucide_icons_flutter | 4.0.5 | MIT (paket); ikon Lucide berlisensi ISC, lihat LICENSE paket | Ikon navigasi, bahaya, kontrol peta, tombol kartu |
| Plus Jakarta Sans (font, berkas `assets/fonts/PlusJakartaSans-Variable.ttf`) | variabel, dari repo google/fonts | SIL OFL 1.1 (teks di `assets/fonts/OFL-PlusJakartaSans.txt`) | Judul besar |
| Inter (font) | berkas di `assets/fonts` | SIL OFL 1.1 (teks di `assets/fonts/Inter-LICENSE.txt`) | Teks isi |

`image` dipatok 4.7.2 lewat `dependency_overrides` karena 4.11 tidak kompatibel dengan Dart bawaan Flutter 3.38.9.

## Peta dasar tambahan
| Layanan | Lisensi data | Catatan pemakaian |
|---|---|---|
| OpenTopoMap | CC-BY-SA 3.0 (peta), data OSM ODbL dan SRTM | Atribusi tampil di peta. Server dikelola sukarelawan dengan batas pemakaian; cukup untuk demo, produksi perlu server ubin sendiri |
| InaRISK BNPB (ImageServer publik) | Lisensi data belum diverifikasi; sumber dicantumkan di peta | Dua lapisan indeks bahaya dasar di menu peta (gunung api dan tanah longsor), memakai lapisan resmi BNPB (MapServer layer_bahaya_*) lengkap dengan simbologinya. Ubin lewat cache backend (memori dan disk, segar 24 jam, dilayani usang bila BNPB gagal) dengan cadangan langsung dari perangkat ke BNPB. Bukan data operasional MAGMA dan bukan peringatan. Perlu konfirmasi syarat pemakaian BNPB sebelum dipakai di luar demo |

| BMKG Data Terbuka | Sesuai ketentuan BMKG, wajib mencantumkan sumber | Gempa terbaru, M 5,0+ dan dirasakan, di tab Kejadian dan sebagai penanda di peta, lewat backend Node (cache 2 menit). Matikan dengan `ENABLE_BMKG=false` |
| Open-Meteo | Data CC BY 4.0, gratis untuk nonkomersial | Prakiraan hujan dan angin, lewat backend Node (cache 30 menit, koordinat dibulatkan ~1 km). Matikan dengan `ENABLE_OPENMETEO=false` |

## Paket aplikasi untuk notifikasi
| Paket | Versi | Lisensi |
|---|---|---|
| flutter_local_notifications | 22.3.3 | BSD-3-Clause |
| workmanager | 0.10.10 | MIT |
| com.android.tools:desugar_jdk_libs | 2.1.4 | GPL-2.0 dengan Classpath Exception |

## Daftar lengkap paket Flutter (`app/pubspec.lock`)
Disusun 13 Des 2026 dari `pubspec.lock` (94 paket). Lisensi diklasifikasikan dengan membaca berkas LICENSE tiap paket di cache pub;
klasifikasi memakai pencocokan teks, jadi hal yang meragukan ditandai. Jenis: `main` = dipakai langsung, `transitive` = dibawa paket lain,
`dev` = alat uji, tidak masuk aplikasi.
Paket `dbus`, `geoclue`, `gsettings` berlisensi MPL-2.0 dan kemungkinan dibawa plugin lokasi atau notifikasi untuk target Linux desktop, yang tidak kami build (belum diverifikasi satu per satu).

| Paket | Versi | Lisensi (dibaca dari berkas LICENSE) | Jenis |
|---|---|---|---|
| archive | 4.7.1 | MIT | transitive |
| args | 2.7.0 | BSD-3-Clause | transitive |
| async | 2.13.1 | BSD-3-Clause | transitive |
| boolean_selector | 2.1.2 | BSD-3-Clause | transitive |
| characters | 1.4.1 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| clock | 1.1.3 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| code_assets | 1.2.1 | BSD-3-Clause | transitive |
| collection | 1.19.1 | BSD-3-Clause | transitive |
| crypto | 3.0.8 | BSD-3-Clause | transitive |
| cupertino_icons | 1.0.9 | MIT | main |
| dart_earcut | 1.2.0 | MIT | transitive |
| dart_polylabel2 | 1.0.0 | BSD-3-Clause | transitive |
| dbus | 0.7.15 | MPL-2.0 | transitive |
| fake_async | 1.3.3 | Apache-2.0 | transitive |
| ffi | 2.2.0 | BSD-3-Clause | transitive |
| ffi_leak_tracker | 0.1.2 | BSD-3-Clause | transitive |
| file | 7.0.1 | BSD-3-Clause | transitive |
| fixnum | 1.1.1 | BSD-3-Clause | transitive |
| flutter | SDK Flutter | BSD-3-Clause (lisensi Flutter) | main |
| flutter_lints | 6.0.0 | BSD-3-Clause | dev |
| flutter_map | 8.3.2 | BSD-3-Clause | main |
| flutter_test | SDK Flutter | BSD-3-Clause (lisensi Flutter) | dev |
| flutter_web_plugins | SDK Flutter | BSD-3-Clause (lisensi Flutter) | transitive |
| geoclue | 0.1.1 | MPL-2.0 | transitive |
| geolocator | 14.1.2 | MIT | main |
| geolocator_android | 5.2.1 | MIT | transitive |
| geolocator_apple | 2.4.4 | MIT | transitive |
| geolocator_linux | 0.2.6 | MIT | transitive |
| geolocator_platform_interface | 4.4.1 | MIT | transitive |
| geolocator_web | 4.1.4 | MIT | transitive |
| geolocator_windows | 0.2.5 | MIT | transitive |
| gsettings | 0.2.8 | MPL-2.0 | transitive |
| hooks | 2.0.2 | BSD-3-Clause | transitive |
| http | 1.7.0 | BSD-3-Clause | main |
| http_parser | 4.1.3 | BSD-3-Clause | transitive |
| intl | 0.20.3 | BSD-3-Clause | main |
| jni | 1.2.1 | BSD-3-Clause | transitive |
| jni_flutter | 1.1.0 | BSD-3-Clause | transitive |
| jni_util | 1.0.0 | BSD-3-Clause | transitive |
| latlong2 | 0.10.1 | Apache-2.0 | main |
| leak_tracker | 11.0.2 | BSD-3-Clause | transitive |
| leak_tracker_flutter_testing | 3.0.10 | BSD-3-Clause | transitive |
| leak_tracker_testing | 3.0.2 | BSD-3-Clause | transitive |
| lints | 6.1.0 | BSD-3-Clause | transitive |
| listen | 1.0.1 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| logging | 1.3.0 | BSD-3-Clause | transitive |
| matcher | 0.12.20 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| material_color_utilities | 0.13.0 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| meta | 1.19.0 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| mgrs_dart | 3.0.0 | MIT | transitive |
| objective_c | 9.5.0 | BSD-3-Clause | transitive |
| package_config | 2.2.0 | BSD-3-Clause | transitive |
| package_info_plus | 10.2.2 | BSD-3-Clause | transitive |
| package_info_plus_platform_interface | 4.1.0 | BSD-3-Clause | transitive |
| path | 1.9.1 | BSD-3-Clause | transitive |
| path_provider | 2.1.6 | BSD-3-Clause | transitive |
| path_provider_android | 2.3.1 | BSD-3-Clause | transitive |
| path_provider_foundation | 2.6.0 | BSD-3-Clause | transitive |
| path_provider_linux | 2.2.2 | BSD-3-Clause | transitive |
| path_provider_platform_interface | 2.1.3 | BSD-3-Clause | transitive |
| path_provider_windows | 2.3.0 | BSD-3-Clause | transitive |
| petitparser | 7.0.2 | MIT | transitive |
| platform | 3.1.6 | BSD-3-Clause | transitive |
| plugin_platform_interface | 2.1.8 | BSD-3-Clause | transitive |
| posix | 6.5.4 | MIT | transitive |
| proj4dart | 3.0.1 | MIT | transitive |
| pub_semver | 2.2.1 | BSD-3-Clause | transitive |
| record_use | 0.6.0 | BSD-3-Clause | transitive |
| shared_preferences | 2.5.5 | BSD-3-Clause | main |
| shared_preferences_android | 2.4.23 | BSD-3-Clause | transitive |
| shared_preferences_foundation | 2.5.7 | BSD-3-Clause | transitive |
| shared_preferences_linux | 2.4.1 | BSD-3-Clause | transitive |
| shared_preferences_platform_interface | 2.4.2 | BSD-3-Clause | transitive |
| shared_preferences_web | 2.4.3 | BSD-3-Clause | transitive |
| shared_preferences_windows | 2.4.1 | BSD-3-Clause | transitive |
| simple_sparse_list | 0.1.4 | BSD-3-Clause | transitive |
| sky_engine | SDK Flutter | BSD-3-Clause (lisensi Flutter) | transitive |
| source_span | 1.10.2 | BSD-3-Clause | transitive |
| stack_trace | 1.12.2 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| stream_channel | 2.1.4 | BSD-3-Clause | transitive |
| string_scanner | 1.4.1 | BSD-3-Clause | transitive |
| term_glyph | 1.2.2 | BSD-3-Clause | transitive |
| test_api | 0.7.14 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| typed_data | 1.4.0 | BSD-3-Clause | transitive |
| unicode | 1.1.9 | BSD-3-Clause | transitive |
| uuid | 4.7.0 | MIT | transitive |
| vector_math | 2.4.4 | belum diverifikasi (berkas lisensi tidak ada di cache lokal) | transitive |
| vm_service | 15.4.0 | BSD-3-Clause | transitive |
| web | 1.1.1 | BSD-3-Clause | transitive |
| win32 | 6.4.0 | BSD-3-Clause | transitive |
| wkt_parser | 2.0.0 | MIT | transitive |
| xdg_directories | 1.1.0 | BSD-3-Clause | transitive |
| xml | 6.6.1 | MIT | transitive |
| yaml | 3.1.4 | MIT | transitive |

## Daftar lengkap paket backend Node (produksi, `backend/package-lock.json`)
Disusun 13 Des 2026. Paket alat uji (122 paket, vitest, typescript, tsx, dan turunannya) tidak masuk image produksi.

| Paket | Versi | Lisensi |
|---|---|---|
| @fastify/ajv-compiler | 4.0.9 | MIT |
| @fastify/cors | 10.1.0 | MIT |
| @fastify/deepmerge | 3.2.4 | MIT |
| @fastify/error | 4.3.0 | MIT |
| @fastify/fast-json-stringify-compiler | 5.2.0 | MIT |
| @fastify/forwarded | 3.1.2 | MIT |
| @fastify/merge-json-schemas | 0.2.2 | MIT |
| @fastify/proxy-addr | 5.1.3 | MIT |
| @fastify/rate-limit | 10.3.0 | MIT |
| @lukeed/ms | 2.0.2 | MIT |
| @pinojs/redact | 0.4.0 | MIT |
| abstract-logging | 2.0.1 | MIT |
| ajv | 8.20.0 | MIT |
| ajv-formats | 3.0.1 | MIT |
| atomic-sleep | 1.0.0 | MIT |
| avvio | 9.3.1 | MIT |
| cookie | 2.0.2 | MIT |
| dequal | 2.0.3 | MIT |
| fast-decode-uri-component | 1.0.1 | MIT |
| fast-deep-equal | 3.1.3 | MIT |
| fast-json-stringify | 7.4.1 | MIT |
| fast-querystring | 1.1.2 | MIT |
| fast-uri | 3.1.9 | BSD-3-Clause |
| fast-uri | 4.2.4 | BSD-3-Clause |
| fastify | 5.12.8 | MIT |
| fastify-plugin | 5.1.0 | MIT |
| fastq | 1.20.3 | ISC |
| find-my-way | 9.10.2 | MIT |
| ipaddr.js | 2.5.0 | MIT |
| json-schema-ref-resolver | 3.0.1 | MIT |
| json-schema-traverse | 1.0.0 | MIT |
| light-my-request | 6.8.3 | BSD-3-Clause |
| mnemonist | 0.40.0 | MIT |
| obliterator | 2.0.5 | MIT |
| on-exit-leak-free | 2.1.2 | MIT |
| pino | 10.4.0 | MIT |
| pino-abstract-transport | 3.0.0 | MIT |
| pino-std-serializers | 7.1.0 | MIT |
| process-warning | 5.1.1 | MIT |
| quick-format-unescaped | 4.0.4 | MIT |
| real-require | 1.0.0 | MIT |
| require-from-string | 2.0.2 | MIT |
| ret | 0.5.1 | MIT |
| reusify | 1.1.0 | MIT |
| rfdc | 1.4.1 | MIT |
| safe-regex2 | 5.1.2 | MIT |
| safe-stable-stringify | 2.5.0 | MIT |
| secure-json-parse | 4.1.1 | BSD-3-Clause |
| semver | 7.8.6 | ISC |
| set-cookie-parser | 4.0.0 | MIT |
| sonic-boom | 4.2.1 | MIT |
| split2 | 4.2.0 | ISC |
| thread-stream | 4.2.1 | MIT |
| toad-cache | 3.7.4 | MIT |
| zod | 4.6.7 | MIT |

## Alat pembuat video demo (di luar aplikasi dan di luar repo)

Tidak ikut dikirim dalam aplikasi; dicatat agar pengungkapan komponen lengkap.

| Alat | Versi | Lisensi | Keterangan |
|---|---|---|---|
| Remotion (remotion, @remotion/cli) | 4.0.549 | Lisensi Remotion (SEE LICENSE IN LICENSE.md), bukan OSI; gratis untuk individu dan organisasi berpenghasilan hingga 3 karyawan, tim kami 3 orang | menyusun video dari klip layar emulator |
| edge-tts | 7.4.2 | LGPL-3.0 (dan MIT untuk srt.py) | suara narasi; layanan teks-ke-suara Microsoft Edge dipanggil lewat internet |
| Google Chrome | terpasang di mesin | proprietary (Chrome), kode inti Chromium BSD-3-Clause | dipakai Remotion untuk merender bingkai |
| FFmpeg | terpasang di mesin | LGPL/GPL tergantung build | memotong dan menggabung audio dan video |
