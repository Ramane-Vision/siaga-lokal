import assert from "node:assert/strict";
import { test } from "vitest";
import { allowedPhotoUrl, fetchPhoto } from "./photo.js";

test("hanya alamat gambar MAGMA yang diterima", () => {
  assert.ok(allowedPhotoUrl("https://magma.vsi.esdm.go.id/img/crs/a.png"));
  for (const bad of [
    "http://magma.vsi.esdm.go.id/img/a.png",
    "https://magma.vsi.esdm.go.id.evil.test/img/a.png",
    "https://magma.vsi.esdm.go.id/img/../admin",
    "https://127.0.0.1/img/a.png",
    "bukan url",
    null,
  ]) {
    assert.equal(allowedPhotoUrl(bad), null, String(bad));
  }
});

test("menolak respons yang bukan gambar", async () => {
  const url = allowedPhotoUrl("https://magma.vsi.esdm.go.id/img/a.png")!;
  const html = async () => new Response("<html>", { headers: { "content-type": "text/html" } });
  await assert.rejects(fetchPhoto(url, html));
  const png = async () => new Response(new Uint8Array([1, 2]), { headers: { "content-type": "image/png" } });
  assert.equal((await fetchPhoto(url, png)).type, "image/png");
});
