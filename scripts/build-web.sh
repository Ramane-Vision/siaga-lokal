#!/usr/bin/env bash
# Membangun Flutter Web untuk deploy. API_BASE = alamat publik situs (backend lewat /api di domain yang sama).
# Contoh: API_BASE=https://siaga.contoh.id ./scripts/build-web.sh
set -euo pipefail

: "${API_BASE:?Isi API_BASE, mis. API_BASE=https://siaga.contoh.id}"

cd "$(dirname "$0")/../app"
flutter build web --release --dart-define=API_BASE="${API_BASE%/}"
echo "Selesai: app/build/web"
