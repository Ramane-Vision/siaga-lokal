# Siaga Lokal

Siaga Lokal is a local disaster-awareness app that helps users understand geological risks around their location. It shows MAGMA risk zones, the nearest assembly points or shelters, and offline-friendly safety cards.

## Features

- View geological risk zones around the user's location.
- Find the nearest assembly points and shelters.
- Save an offline safety card with a QR code, route, and emergency information.
- Use cached data when the network is unavailable.
- Responsive UI for mobile and desktop.

## UI

### Mobile Home
![Mobile home](img/01-beranda.png)

### Assembly Points
![Assembly points](img/02-titik-kumpul.png)

### Offline Mode
![Offline mode](img/03-offline.png)

### Web Desktop
![Web desktop](img/04-web-desktop.png)

## Tech Stack

- **Frontend:** Flutter
- **Backend:** Node.js, Fastify, and TypeScript
- **Data:** MAGMA Indonesia, OpenStreetMap, and OSRM
- **Deployment:** Docker Compose and Caddy

## Run the Frontend

Flutter runs with mock data by default.

```bash
cd app
flutter pub get
flutter run -d chrome
```

To connect it to the local backend:

```bash
flutter run -d chrome --dart-define=API_BASE=http://localhost:8080
```

## Run the Backend

Requirements: Node.js 20 or newer.

```bash
cp .env.example backend/.env
cd backend
npm install
npm run dev
```

Fill `MAGMA_APP_ID` and `MAGMA_SECRET_KEY` in `backend/.env` before running against real MAGMA data.

## Run with Docker

```bash
cp .env.example backend/.env
SITE_ADDRESS=localhost docker compose up -d --build
```

Open `http://localhost`.
