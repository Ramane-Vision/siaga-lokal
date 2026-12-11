import { describe, expect, it } from "vitest";
import { excerpt, htmlToText, projectEarthquake, projectGroundMovement, projectVona } from "./latest.js";

describe("htmlToText", () => {
  it("membuang tag dan skrip tanpa mengubah teks", () => {
    const t = htmlToText('<p class="x">Satu &ndash; dua&nbsp;tiga</p><script>alert(1)</script><p>4&deg; LU</p>');
    expect(t).toBe("Satu – dua tiga\n4° LU");
    expect(t).not.toContain("<");
    expect(t).not.toContain("alert");
  });
  it("daftar bernomor/berbutir jadi baris terpisah", () => {
    expect(htmlToText("<ol><li>A</li><li>B</li></ol>")).toBe("• A\n• B");
  });
  it("entitas numerik tidak valid dibiarkan", () => {
    expect(htmlToText("x &#99999999; y")).toBe("x &#99999999; y");
  });
  it("bukan string menghasilkan teks kosong", () => {
    expect(htmlToText(null)).toBe("");
  });
});

describe("excerpt", () => {
  it("memotong di batas kata dan menandai terpotong", () => {
    const r = excerpt("aaa bbb ccc ddd eee", 12);
    expect(r.truncated).toBe(true);
    expect(r.text.endsWith("…")).toBe(true);
  });
  it("teks pendek tidak diubah", () => {
    expect(excerpt("pendek", 50)).toEqual({ text: "pendek", truncated: false });
  });
});

describe("proyeksi respons MAGMA (bentuk dari respons nyata 11 Des 2026)", () => {
  it("gempa", () => {
    const p = projectEarthquake({
      success: true,
      data: {
        id: "e1", judul: "ANALISIS", magnitude: 5.4, kedalaman: 10, lokasi: "MELONGUANE-SULUT",
        local_datetime: "2026-11-22 14:54:39", time_zone: "WIB", berpotensi_tsunami: false,
        rekomendasi: "<p>1. Tetap tenang.</p>", share: { url: "https://magma.esdm.go.id/x" },
      },
    });
    expect(p).toMatchObject({ magnitude: 5.4, berpotensi_tsunami: false, rekomendasi: "1. Tetap tenang." });
    expect(p.tautan).toBe("https://magma.esdm.go.id/x");
  });
  it("gerakan tanah: laporan panjang dipotong dan diberi tautan", () => {
    const p = projectGroundMovement({
      data: {
        laporan: { id: "g1", judul: "Laporan  A", deskripsi: `<p>${"kata ".repeat(400)}</p>`, local_datetime: "2026-11-25 12:21:00" },
        rekomendasi: ["<p>panjang</p>"],
        share: { url: "https://magma.esdm.go.id/g" },
      },
    });
    expect(p.judul).toBe("Laporan A");
    expect(p.kutipan_terpotong).toBe(true);
    expect(p.kutipan.length).toBeLessThanOrEqual(601);
    expect(JSON.stringify(p).length).toBeLessThan(1500);
  });
  it("vona: kode warna disalin apa adanya", () => {
    const p = projectVona({ data: { noticenumber: "2026SMR2332", volcano: "Semeru", cu_code: "ORANGE", prev_code: "ORANGE", issued_utc: "2026-12-11T16:51:10Z" } });
    expect(p).toMatchObject({ gunung: "Semeru", kode_warna: "ORANGE", nomor: "2026SMR2332" });
  });
  it("respons kosong tidak melempar galat", () => {
    expect(projectVona(null).gunung).toBeNull();
    expect(projectEarthquake({}).magnitude).toBeNull();
  });
});
