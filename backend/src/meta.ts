import type { Fetched } from "./cache.js";

export const SOURCE = "MAGMA Indonesia, PVMBG";
export const SAFE_POINTS_SOURCE =
  "Titik kumpul: OpenStreetMap contributors. Zona bahaya: MAGMA Indonesia, PVMBG";
export const DISCLAIMER =
  "Siaga Lokal bukan kanal peringatan resmi PVMBG. Untuk keputusan keselamatan, rujuk magma.esdm.go.id dan arahan BPBD setempat.";

export interface Meta {
  source: string;
  fetched_at: string; // ISO 8601 (UTC)
  stale: boolean;
  disclaimer: string;
}

export interface Envelope<T> {
  data: T;
  meta: Meta;
}

export function envelope<T>(f: Fetched<T>, source: string = SOURCE): Envelope<T> {
  return {
    data: f.value,
    meta: {
      source,
      fetched_at: new Date(f.fetchedAt).toISOString(),
      stale: f.stale,
      disclaimer: DISCLAIMER,
    },
  };
}
