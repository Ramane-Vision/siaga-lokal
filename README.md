# Siaga Lokal

**Data bahaya geologi resmi, untuk tempat Anda berada.** Siaga Lokal shows the geological hazards recorded at your location, using official data from MAGMA Indonesia (PVMBG), and stays useful when the signal drops. Built by team "ceo antropic" for the MAGMA API Hackathon 2026.

| | |
|---|---|
| Web app | https://siagalokal.dev (no login needed) |
| Demo video (3:50, Indonesian) | https://youtu.be/iFwTQKyPy2A |
| Android APK | [Latest release](https://github.com/Ramane-Vision/siaga-lokal/releases/latest) |
| Submission guide for judges | [`docs/pengumpulan.md`](docs/pengumpulan.md) |
| If live data does not appear | [`docs/kendala-akses-api.md`](docs/kendala-akses-api.md) |
| Components and licenses | [`docs/komponen.md`](docs/komponen.md) |
| AI usage | [`docs/penggunaan-ai.md`](docs/penggunaan-ai.md) |

> Siaga Lokal is **not an official PVMBG warning channel**. For safety decisions, use magma.esdm.go.id and the guidance of your local disaster agency (BPBD).

## Ringkasan untuk juri

**Masalah.** Data bahaya geologi resmi sudah tersedia, tetapi warga sulit menjawab pertanyaan sederhana: apa artinya untuk tempat saya tinggal, dan apa yang harus saya lakukan?

**Solusi.** Siaga Lokal mencocokkan satu titik lokasi dengan data MAGMA, lalu menyajikannya dalam empat tab:

1. **Beranda:** zona gunung api, gerakan tanah, gempa bumi, dan tsunami di lokasi Anda, dengan penjelasan resmi dan arti istilah.
2. **Peta:** enam lapisan bahaya berlegenda (empat dari MAGMA, dua dari InaRISK BNPB), gunung api terdekat, dan gempa BMKG.
3. **Kejadian:** status gunung api per level, laporan harian, letusan, VONA, gempa bumi, dan gerakan tanah.
4. **Siaga:** rekomendasi resmi sebagai langkah, titik kumpul dengan rute jalan kaki, Kartu Siaga Warga, dan nomor darurat.

**Cara mencoba.** Buka https://siagalokal.dev, pilih "Malang, Jawa Timur" dari daftar lokasi, lalu buka tab satu per satu. Kode dan bagian teknis README ini berbahasa Inggris, antarmuka aplikasinya berbahasa Indonesia.

## Screenshots

Phone layout: Home, Map, Events, Siaga, and assembly points.

![Siaga Lokal on a phone: Home, Map with the ground movement layer, Events, Siaga, and assembly points](img/tampilan-hp.jpg)

Web layout at 1440 x 900.

![Siaga Lokal on a laptop: Home, Map, Events, and Siaga](img/tampilan-web.jpg)

The six map layers around Semeru. Top row: volcano hazard zones, recommendation zone, ground movement susceptibility (MAGMA). Bottom row: monthly ground movement forecast (MAGMA), volcano hazard index and landslide hazard index (InaRISK BNPB).

![Six hazard layers around Semeru](img/lapisan-peta.jpg)

All screenshots were taken on 13 Dec 2026 from the live service with the location set to Malang. The Map screen in the first image is the Android app; the others are the web build.

## What it does

- **Hazard zones at a point.** From GPS, up to three saved places, or a manual pick. MAGMA's zone text and level are shown as returned, without reinterpretation. A hazard type is marked "recorded" only when MAGMA returns a zone of that type for the point. A point with no zone says plainly that this is not a guarantee of safety.
- **Map.** Topographic base map, your position, volcanoes at level II and above, and a danger circle per volcano. BMKG earthquake reports appear as markers with their own source and time. The circle radius is the farthest distance named in MAGMA's recommendation text, so it is a simplification: real hazards can follow rivers and sectors, and being outside the circle does not mean being safe. Four official MAGMA layers can be switched on, each with its own legend: volcano hazard zones, recommendation zones, ground movement susceptibility, and the monthly ground movement forecast. Two optional InaRISK BNPB hazard-index layers are labeled separately as baseline data, not live warnings or MAGMA zones.
- **Assembly points with walking routes.** Points come from OpenStreetMap, routes from OSRM, and each point is checked against MAGMA's zones. Coverage of OpenStreetMap in Indonesia is uneven and some points are ordinary shelters, so this list is not an evacuation recommendation.
- **Latest events.** Newest eruption (with photo), VONA, earthquake and ground movement reports from MAGMA, a daily activity report per volcano, and earthquakes from BMKG, including whether any of them is reported as having tsunami potential. Every item carries its source and the age of the data. Volcano status is shown per level.
- **Weather.** Rain and wind at the location from Open-Meteo, labelled as a model forecast, not a warning.
- **Community Safety Card (Kartu Siaga Warga).** One page with the recorded zones, the age of the data and a QR code for the location. It can be shared or saved as a PDF.
- **Offline.** The last result is stored on the device and is labelled "old data" when it is older than 30 minutes or comes from cache.
- **Local notifications** for new events. Off until switched on, checked roughly every 15 minutes, so they can be late. They do not replace official alerts.
- **Accessibility.** Tap targets of at least 48 px, text scaling up to 160%, and animations follow the reduce-motion setting.

## Web version

The same Flutter code also runs in a browser at https://siagalokal.dev, and the layout follows the screen:

| Screen | Navigation | Content |
|---|---|---|
| Phone, or tablet in portrait (under 840 px wide) | bottom bar | one column |
| Tablet in landscape, laptop (840 px and wider), or a phone turned sideways | side rail | one column, up to 760 px wide |
| Wide screen (1180 px and wider) | side rail | Home and Events in two columns, up to 1120 px wide; the Map tab shows its information in a 400 px side panel next to the map |

- **Keyboard.** Keys 1 to 4 switch between Home, Map, Events and Siaga.
- **Same data and rules.** The web build talks to the same backend as the Android app, with the same source labels and "old data" handling.
- **What differs from Android.** Local notifications and the background check are Android only.
- **Not tested.** We have not tested Safari or Firefox, a touch laptop, or text scaled to 160% on screens wider than 1180 px.

## How the MAGMA API is used

All MAGMA calls go through our backend. The app never holds a credential.

| Backend route | MAGMA endpoint |
|---|---|
| `/api/risk` | `/api/public/geohazard/my-location` |
| `/api/volcano/status` | `/api/v2/volcano/list/status-date` |
| `/api/volcano/report` | `/api/v2/volcano/list`, `/api/v2/volcano/var/{code}` |
| `/api/geofence` | `/api/v2/volcano/list`, `/api/v2/volcano/var/{code}` |
| `/api/latest` | `/api/v2/earthquake-tsunami/latest`, `/api/v2/ground-movement/latest`, `/api/v2/volcano/vona/latest`, `/api/v2/volcano/ven/latest` |
| `/api/photo/eruption` | the eruption photo, only from `magma.vsi.esdm.go.id/img/` |
| `/api/map-layer/wms` | Public MAGMA WMS `GetMap` and `GetLegendGraphic`; allowlisted layers only, at most four upstream requests at a time, tiles kept for one hour |

Rules we follow, taken from the hackathon regulations and the organisers' answers:

- Only documented endpoints. A path allowlist in the backend rejects anything else.
- The MAGMA login is reused (limit: one per hour) and a failed login is held back for five minutes. A 429 is handled using `Retry-After`.
- Responses are cached, and nothing polls faster than every 3 seconds.
- Every hazard view shows the source "MAGMA Indonesia, PVMBG", the update time and "not an official PVMBG warning channel". Data older than 30 minutes is labelled "old data".
- Status is never changed, reinterpreted or predicted. No PVMBG, ESDM or Badan Geologi logos are used.
- BMKG, Open-Meteo, OpenStreetMap and OSRM are supplementary sources. BMKG and Open-Meteo can be switched off with `ENABLE_BMKG=false` and `ENABLE_OPENMETEO=false`.

## Archive snapshot (when the server cannot be reached)

The app bundles a snapshot of real server responses (`app/assets/snapshot/snapshot.json`: latest events, volcano status, BMKG quakes, and for each of the six preset places the risk, weather, volcano circles, volcano distances and safe points, plus the activity report of nearby volcanoes). If the API cannot be reached (no network, timeout, 5xx or 429), the app shows that snapshot instead of an error, so the submitted app still runs without a connection.

- The snapshot is never presented as current: every card carries a "DATA ARSIP (snapshot bawaan aplikasi, bukan data terkini)" label with the time it was captured, and the home screen shows an archive banner.
- It is used only for the preset places (and locations within 30 km of one). Anywhere else the app shows the normal error rather than data of another place.
- A server answer always wins. An archive never overwrites data saved on the device, is never saved as cache, and never triggers a notification.
- Map tiles (OpenStreetMap, MAGMA, InaRISK) are not archived.
- Refresh it with `node scripts/capture-snapshot.mjs [base-url]` (Node 20+), then commit the changed JSON.

### Saved MAGMA map tiles

The backend also keeps every MAGMA map tile it fetches on disk (`backend/.cache/magma-tiles`, the same volume as the token cache). A tile younger than one hour is served without contacting MAGMA. If MAGMA stops answering, the saved tile is still served, with `x-cache: stale` and `x-siaga-fetched-at`, and the map legend says "Lapisan tersimpan, diambil ..." with the capture time, so a saved layer is never presented as current. After one failed request the server is not asked again for 30 seconds.

To prepare a demo while MAGMA still answers, run `node scripts/warm-map-tiles.mjs` once (about 120 tiles around Merapi, Malang and Magelang, at least 3 seconds apart, and it stops at the first failure). Do not run it repeatedly or while MAGMA is rejecting requests.

## Architecture

```
Flutter (web / Android)  ->  Node backend (Fastify, TypeScript)  ->  MAGMA API
        |                           |                             ->  BMKG, Open-Meteo
        | map tiles                 +-> /api/safe-points -> safe points service (C#)
        v                                                     -> Overpass (OSM), OSRM
  OpenTopoMap / OpenStreetMap
```

| Part | Technology |
|---|---|
| App | Flutter 3.38 (web and Android), Inter and Plus Jakarta Sans bundled |
| Backend | Node 20+, Fastify, Zod, in-memory TTL cache |
| Safe points service | C# (ASP.NET Core 8), no third-party NuGet packages |
| Production | Docker Compose, Caddy (automatic HTTPS) |

## Running it

Requirements: Flutter SDK and Node 20+. The safe points service (C#) runs through Docker Compose. Without `SAFE_POINTS_URL` the assembly point feature is disabled.

### Mock data (no backend, no MAGMA key)

```bash
cd app
flutter pub get
flutter run -d chrome --web-port 5000
```

Without `API_BASE` the app uses mock data and shows a mock data banner.

### Real MAGMA data

Terminal A, backend:

```bash
cd backend
cp ../.env.example .env     # fill MAGMA_APP_ID and MAGMA_SECRET_KEY from the organisers
npm install
npm run dev                 # http://localhost:8080
```

Terminal B, app:

```bash
cd app
flutter run -d chrome --web-port 5000 --dart-define=API_BASE=http://localhost:8080
```

Use `--web-port 5000`: the default `CORS_ORIGINS` only allows `localhost:5000` and `localhost:8080`.

`backend/.env` holds the team's credentials. Never commit it.

### Tests

```bash
cd app && flutter test && flutter analyze
cd backend && npm test && npm run typecheck
cd safepoints && dotnet test
```

### Build and deploy

```bash
API_BASE=https://your-domain.example ./scripts/build-web.sh
SITE_ADDRESS=your-domain.example docker compose up -d --build

# Android APK (one file per CPU type, much smaller)
cd app && flutter build apk --release --split-per-abi --dart-define=API_BASE=https://your-domain.example
```

Caddy serves the web app and forwards `/api/*` to the backend on the same domain. Do not run `docker compose down -v`: it deletes the volume that holds the cached MAGMA token, and logins are limited to one per hour.

## Repository layout

```
app/        Flutter app (lib/ui, lib/models, lib/state, lib/data, test/)
backend/    MAGMA, BMKG and Open-Meteo proxy, geofence (src/routes, src/magma, tests with vitest)
safepoints/ C# safe points service (SafePoints.Api, SafePoints.Tests)
deploy/     Caddyfile
docs/       Submission material, components and licenses, AI usage, demo
img/        README screenshots, design mockups
scripts/    web build, archive snapshot, map tile warm-up
```

## Known limits

- MAGMA text is sometimes cut off at the source (for example ending in "b*"). It is shown as received.
- The danger circle is a simplification of the recommendation text, not an official zone.
- Assembly points from OpenStreetMap can be missing or unnamed, and are not an evacuation recommendation.
- The region name from MAGMA can differ from the city you picked. The screen states where each name comes from.
- Official MAGMA map layers (WMS) are requested through `/api/map-layer/wms` so web and Android use the same path and browser CORS does not block direct requests. The backend only forwards known layer names and caches successful PNGs. If MAGMA blocks or times out requests from the server, choose the separately labeled InaRISK BNPB baseline layers; these are hazard indices, not operational zones or warnings.
- If the API cannot be reached (MAGMA blocking our server's IP, the team's MAGMA credential expiring around 13 to 14 Dec 2026, or the server being down), the app shows a labelled archive snapshot. Explanation for judges: [docs/kendala-akses-api.md](docs/kendala-akses-api.md).
- Notifications do not replace official alerts. The danger circle alert only works while the app is open.
- The MAGMA credential issued to the team expires around 13 to 14 Dec 2026. After that, data from the server may be cached and labelled "old data".
- Not built: per-region offline maps, and danger circle alerts while the app is closed (they need "always" location permission).

## Submission material

Where to find the documentation, component list, vulnerability scan results, AI usage and demo is listed in [`docs/pengumpulan.md`](docs/pengumpulan.md) (in Indonesian).

## Data sources and attribution

- Hazard data: MAGMA Indonesia, PVMBG.
- Optional baseline hazard-index rasters: InaRISK BNPB ArcGIS ImageServer. These are not current alerts or MAGMA evacuation recommendations.
- Extra earthquakes: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika).
- Rain and wind forecasts: [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0, free for non-commercial use).
- Map and assembly points: © OpenStreetMap contributors (ODbL). Topographic map: OpenTopoMap (CC-BY-SA), SRTM data. Walking routes: OSRM.
- Fonts Inter and Plus Jakarta Sans: SIL Open Font License 1.1, licenses in `app/assets/fonts/`.
- Third-party components and their licenses: [`docs/komponen.md`](docs/komponen.md).

## Team

Team "ceo antropic", three computer engineering students.

| Member | GitHub | Main areas |
|---|---|---|
| Muchammad Noor Arifin | [arilix](https://github.com/arilix) | CI/CD, safe-points service (C#), backend extras |
| Mohammad Khirz El Jausyan | [jausyan](https://github.com/jausyan) | App theme, home page, map layers, UI kit |
| Achmad Naufal Fatkhi | [Ramane-Vision](https://github.com/Ramane-Vision) | MAGMA backend, app features, deployment, documentation |

AI tooling used is listed in `docs/penggunaan-ai.md`.

## License

MIT. See [LICENSE](LICENSE).
