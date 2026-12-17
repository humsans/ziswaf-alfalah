---
name: ziswaf-domain
description: Aturan bisnis ZISWAF Masjid Al Falah Sariasih, struktur 5 kategori dalam satu transaksi, auto-hitung tarif acuan dengan manual override, dan audit log.
---
# ZISWAF Domain Business Logic

1. **Multi-Kategori dalam 1 Transaksi (`transaksi`):**
   Satu kwitansi dapat menggabungkan satu atau lebih kategori berikut secara bersamaan:
   - **Zakat Fitrah:** Mencatat `jumlah_jiwa_fitrah`, `nama_muzakki_fitrah` (array JSONB), serta pembayaran berupa `Uang` (`nominal_fitrah_uang`), `Beras` (`berat_fitrah_beras_kg`), atau kombinasi keduanya dalam satu keluarga.
   - **Zakat Maal:** `nominal_maal`.
   - **Infaq/Shadaqah:** `nominal_infaq`.
   - **Wakaf:** `nominal_wakaf`.
   - **Fidyah:** Mencatat `nama_muzakki_fidyah` (array JSONB), `jumlah_hari_fidyah`, dan `nominal_fidyah`.
2. **Tarif Acuan dengan Override Manual:**
   - Ambil nilai acuan default dari tabel `tarif_acuan` (`fitrah_uang_per_jiwa`, `fitrah_beras_per_jiwa_kg`, `fidyah_uang_per_hari`) yang dikelola `ADMIN`.
   - Ketika petugas mengisi `jumlah_jiwa_fitrah` atau `jumlah_hari_fidyah`, field nominal/berat terisi otomatis (`jumlah * tarif_acuan`), **tetapi input field harus tetap terbuka (editable)** agar petugas bisa mengetik angka manual jika muzakki menghitung berdasarkan standar biaya makanan pokok masing-masing.
3. **Metode Pembayaran & Bukti Transfer:**
   - Mendukung `TUNAI`, `TRANSFER`, atau `KOMBINASI` (`nominal_tunai` + `nominal_transfer` = `total_nominal_uang`).
   - Jika `nominal_transfer > 0`, sediakan input upload gambar `bukti_bayar` (maksimal 10 MB, format JPG/PNG/WebP).
4. **Wilayah Muzakki (`tempat_tinggal`):**
   - Pilihan baku: `RT 01` sampai `RT 12`, serta `UMUM` untuk warga di luar lingkup RT setempat.