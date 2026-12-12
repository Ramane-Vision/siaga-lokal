import { describe, expect, it } from "vitest";
import { projectActivityReport, projectEruption, volcanoCode } from "./latest.js";

describe("projectEruption", () => {
  it("meneruskan teks resmi tanpa tag", () => {
    const r = projectEruption({
      data: { nama_gunung_api: "Semeru", tingkat_aktivitas: "Level III (Siaga)", deskripsi: { visual: "<p>Kolom abu</p>" }, rekomendasi: "1. Jauhi sungai." },
    });
    expect(r).toMatchObject({ gunung: "Semeru", level: "Level III (Siaga)", visual: "Kolom abu", rekomendasi: "1. Jauhi sungai.", foto: null });
  });
});

describe("projectActivityReport", () => {
  it("mengambil laporan pertama", () => {
    const r = projectActivityReport({
      data: [{ gunung_api: { nama: "Semeru", status: 3 }, laporan_terakhir: { tanggal: "2026-12-12", gempa: { deskripsi: ["23 kali gempa Letusan. "] } } }],
    });
    expect(r).toMatchObject({ gunung: "Semeru", level: 3, tanggal: "2026-12-12", gempa: ["23 kali gempa Letusan."] });
  });

  it("aman saat data kosong", () => {
    expect(projectActivityReport({ data: [] })).toMatchObject({ gunung: null, gempa: [] });
  });
});

describe("volcanoCode", () => {
  const list = [{ ga_code: "SMR", ga_nama_gapi: "Semeru" }];
  it("mencocokkan nama", () => expect(volcanoCode(list, "semeru")).toBe("SMR"));
  it("null bila tidak ada", () => expect(volcanoCode(list, "Merapi")).toBeNull());
});
