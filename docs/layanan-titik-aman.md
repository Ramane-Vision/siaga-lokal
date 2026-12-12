# Layanan Titik Aman (C# / ASP.NET Core)

Layanan kecil yang berdiri sendiri. Backend Node (`backend/`) tetap menjadi satu-satunya gerbang
ke klien dan ke API MAGMA. Layanan ini hanya dipanggil oleh backend Node, tidak dibuka ke publik.

```
Flutter  ->  Node /api/safe-points  ->  C# GET /safe-points
                    ^                          |
                    |  GET /api/risk (cache)   |  Overpass (OSM) + OSRM (rute)
                    +--------------------------+
```

## Mengapa lewat Node untuk cek zona
`/api/risk` di Node sudah punya cache, penanganan 429, dan batas penggunaan. Layanan C# **tidak
boleh memanggil MAGMA langsung**; ia memanggil `GET {NODE_BASE_URL}/api/risk?lat&lng` dengan header
`X-Internal-Key`. Dengan begitu semua akses MAGMA lewat satu pintu dan tetap ter-cache.

## Kontrak

### Permintaan (Node -> C#)
`GET /safe-points?lat={}&lng={}&radius_m={}&limit={}&exclude={}`

| Param | Aturan |
|---|---|
| `lat` | -11.5 s/d 6.5 |
| `lng` | 94.5 s/d 141.5 |
| `radius_m` | 200 s/d 5000, default 3000 |
| `limit` | 1 s/d 10, default 5 |
| `exclude` | opsional, daftar dipisah koma dari `volcano,ground_movement,earthquake,tsunami`. Titik yang berada di zona jenis itu dibuang dari hasil |

Header wajib: `X-Internal-Key: <INTERNAL_KEY>`. Tanpa itu atau salah: `401`.
Input di luar aturan: `400` dengan `{ "error": "..." }`.

### Respons `200`
Contoh lengkap: [`fixtures/safe-points.sample.json`](fixtures/safe-points.sample.json) (data contoh, bukan nyata).

```json
{
  "origin": { "lat": -7.5, "lng": 110.4 },
  "points": [
    {
      "id": "node/123456",
      "name": "Nama dari tag OSM, boleh null",
      "kind": "assembly_point",
      "lat": -7.51, "lng": 110.41,
      "distance_m": 1450,
      "zones": [ { "type": "earthquake", "label": "teks apa adanya dari MAGMA", "level": "Rendah" } ],
      "route": { "distance_m": 1800, "duration_s": 1300, "profile": "foot", "geometry": [[-7.5,110.4],[-7.51,110.41]] }
    }
  ],
  "attribution": ["© OpenStreetMap contributors (ODbL)", "Rute: OSRM"],
  "generated_at": "2026-12-12T03:00:00Z",
  "fetched_at": "2026-12-12T02:40:00Z",
  "stale": false
}
```

- `kind`: nilai tag OSM yang dipakai (`assembly_point`, `shelter`, dan sebagainya).
- `zones`: zona resmi MAGMA yang mencakup titik itu. Array kosong berarti **tidak tercatat zona pada titik itu**, bukan "aman".
- `route`: boleh `null` bila OSRM gagal. Titik tetap dikembalikan dengan jarak garis lurus (`distance_m` di tingkat titik).
- `route.profile`: `"foot"` bila layanan yakin `duration_s` adalah waktu **jalan kaki**; `"unverified"` bila tidak (mis. `OSRM_BASE_URL` menunjuk server demo yang hanya punya profil mobil). Klien **tidak boleh** menulis "jalan kaki" kecuali `"foot"`. Layanan menilai dari kecepatan rata-rata (`distance_m / duration_s` maksimal 3 m/s); bawaan memakai instance OSRM profil kaki (`routing.openstreetmap.de/routed-foot`).
- `geometry`: pasangan `[lat, lng]` (bukan GeoJSON `[lng, lat]`). Jaga urutannya konsisten.
- `fetched_at`: kapan daftar titik terakhir diambil dari OpenStreetMap (UTC). `generated_at` hanya saat respons dibuat, bukan umur data.
- `stale`: `true` bila Overpass gagal dan daftar disajikan dari simpanan yang sudah lewat 24 jam (maksimal 7 hari). Klien **wajib** menampilkan umur data (`fetched_at`) dan menandainya "data lama" bila `stale`.
- Urutan `points`: jarak terdekat dulu. **Jangan** menyusun skor "keamanan" sendiri.

### Kegagalan
- Overpass/OSRM mati: kembalikan `502` dengan `{ "error": "..." }`. Node akan meneruskan sebagai 503 ke klien, dan klien menampilkan "data titik kumpul belum tersedia".
- Tidak ada titik di radius: `200` dengan `points: []`.

## Aturan yang wajib dipatuhi (dari peraturan dan chat panitia)
1. **Tidak mengubah makna zona bahaya.** Teks `label` dan `level` diteruskan apa adanya dari MAGMA. Tidak ada klaim "aman", "disarankan", atau prediksi.
2. **Hanya endpoint yang ada di dokumentasi MAGMA.** Cek zona hanya lewat `/api/risk` Node.
3. **Atribusi OSM wajib** (ODbL) di `attribution` dan di UI.
4. **Overpass:** instance publik punya kebijakan penggunaan. Batasi satu kueri per permintaan, beri `User-Agent` yang jelas, **cache hasil per sel koordinat** (bulatkan 3 desimal + radius) minimal 24 jam. Jangan mengambil area luas secara massal.
5. **OSRM:** server demo publik hanya untuk demo, batas sekitar 1 permintaan/detik. Beri timeout 8 detik dan jangan mengulang tanpa jeda. Catat di dokumentasi bahwa produksi memakai instance sendiri.
6. **Cek zona maksimal sebanyak `limit` titik per permintaan**, paralelnya dibatasi 3. Hasil sudah ter-cache di Node.
7. **Validasi semua input** (lihat tabel), tanpa fitur unggah atau admin.
8. **Tidak ada secret di kode.** `INTERNAL_KEY`, `NODE_BASE_URL` lewat environment variable.
9. **Open source semua:** daftar paket NuGet, versi, dan lisensinya masuk `docs/komponen.md`. Lampirkan hasil `dotnet list package --vulnerable`.

## Simpanan dan pemanasan
Instance Overpass publik sering penuh, jadi hasil disimpan di disk (`DATA_DIR`, volume `safepoints_data`) dan bertahan melewati restart.
Urutan: memori (24 jam) → simpanan disk yang masih segar → Overpass → bila gagal, simpanan lama sampai 7 hari dengan `stale: true` → bila tidak ada, 502.
`WARMUP_LOCATIONS` (`lat,lng;lat,lng`) mengisi simpanan lebih dulu untuk lokasi demo dan menyegarkannya tiap 20 jam. Radius pemanasan 3000 m (bawaan),
dan sel koordinat dibulatkan 3 desimal: lokasi yang koordinatnya sama persis dengan yang dipanaskan akan kena simpanan.

## Keputusan terbuka (didiskusikan tim dulu)
Nilai `exclude` default. Hampir seluruh Indonesia masuk kawasan rawan gempa tingkat rendah, jadi
membuang semua titik yang berada di zona apa pun akan menyisakan hampir nol hasil. Usul awal:
`exclude=volcano` saja, sisanya tetap ditampilkan dengan zonanya. Konfigurasinya ada di
`SAFE_POINTS_EXCLUDE` pada backend Node.

## Konfigurasi
| Variabel | Pihak | Keterangan |
|---|---|---|
| `INTERNAL_KEY` | Node & C# | Kunci bersama, minimal 16 karakter acak |
| `NODE_BASE_URL` | C# | Alamat backend Node, mis. `http://backend:8080` |
| `SAFE_POINTS_URL` | Node | Alamat layanan C#, mis. `http://safepoints:5080` |
| `OVERPASS_URL` | C# | Opsional. Daftar instance Overpass dipisah koma, dicoba berurutan. Kosong = bawaan |
| `OSRM_BASE_URL` | C# | Opsional. Bawaan: instance profil kaki FOSSGIS |
| `DATA_DIR` | C# | Folder simpanan titik kumpul. Kosong = tanpa simpanan disk (di Docker: `/data`) |
| `WARMUP_LOCATIONS` | C# | Opsional. Lokasi yang dipanaskan, `lat,lng;lat,lng` |
| `SAFE_POINTS_EXCLUDE` | Node | Default `exclude`, lihat keputusan terbuka |

## Definisi selesai
- `GET /safe-points` sesuai kontrak, lolos validasi, memakai cache, tes unit untuk parsing Overpass dan pemetaan respons.
- Berjalan di Docker (`Dockerfile` + masuk `docker-compose.yml`).
- Daftar paket dan lisensi tercatat, `dotnet list package --vulnerable` bersih.
