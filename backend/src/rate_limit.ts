/**
 * Batas laju khusus ubin peta. Hitungannya terpisah dari batas umum (120 per menit), karena satu layar peta
 * bisa meminta puluhan ubin dan dulu menghabiskan jatah data penting seperti /api/risk.
 */
export const TILE_RATE_LIMIT = { max: 600, timeWindow: "1 minute" };
