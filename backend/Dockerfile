# Konteks build: akar repo (docker compose build). Tanpa secret di image; semuanya dari env saat runtime.
FROM node:22-alpine AS build
WORKDIR /app
COPY backend/package.json backend/package-lock.json ./
RUN npm ci
COPY backend/tsconfig.json ./
COPY backend/src ./src
RUN npm run build

FROM node:22-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY backend/package.json backend/package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY --from=build /app/dist ./dist
# Direktori cache token (volume) harus bisa ditulis user non-root.
RUN mkdir -p .cache && chown node:node .cache
USER node
EXPOSE 8080
CMD ["node", "dist/server.js"]
