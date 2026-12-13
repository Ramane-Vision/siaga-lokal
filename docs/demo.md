# Demonstrasi aplikasi

Tangkapan layar di bawah diambil 12 Des 2026 sekitar pukul 23.55 WIB dari aplikasi Android (emulator) yang terhubung ke server publik
dengan **data MAGMA asli**, bukan data tiruan. Lokasi uji: koordinat -7,54; 110,45 (Boyolali, Jawa Tengah).

## Langkah mencoba

1. Buka aplikasi. Izinkan lokasi, atau pilih lokasi dari daftar.
2. **Beranda:** kabupaten/kota, empat jenis bahaya ditandai "Tercatat" hanya bila MAGMA mengembalikan zona untuk titik itu, lalu kartu zona dengan teks resmi apa adanya.
3. **Peta:** peta OpenStreetMap dengan pilihan lapisan resmi MAGMA dan legendanya.
4. **Kejadian:** status gunung api per level dan kejadian terbaru (gempa bumi, VONA, gerakan tanah), masing-masing dengan sumber dan umur data.
5. **Siaga:** rekomendasi resmi MAGMA dari laporan gempa terbaru, titik kumpul, dan Kartu Siaga Warga (QR lokasi, bagikan, salin).
6. Matikan jaringan: hasil terakhir tetap tampil dan berlabel "data lama" bila sudah lebih dari 30 menit.

## Tangkapan layar

| Beranda | Peta |
|---|---|
| ![Beranda](../img/demo-beranda.png) | ![Peta](../img/demo-peta.png) |

| Kejadian | Siaga |
|---|---|
| ![Kejadian](../img/demo-kejadian.png) | ![Siaga](../img/demo-siaga.png) |

## Catatan

- Setiap tampilan menyertakan sumber "MAGMA Indonesia, PVMBG", waktu pembaruan, dan "Bukan kanal peringatan resmi PVMBG".
- Sebagian teks MAGMA terpotong di sumbernya (misalnya berakhir "b*" atau "erosi ku*") dan ada kata berulang ("sering terjadi sering terjadi"). Aplikasi menampilkannya apa adanya.
- Video demonstrasi: belum ada.
