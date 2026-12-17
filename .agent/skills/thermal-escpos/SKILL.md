---
name: thermal-escpos
description: Implementasi cetak struk thermal Bluetooth Classic (SPP/RFCOMM) di Flutter dengan dukungan lebar kertas dinamis 58mm (32 kolom) dan 80mm (48 kolom).
---
# Thermal ESC/POS Printing Guidelines (Flutter)

1. **Pemrosesan 100% di Client (Mobile):**
   - Rendering struk dilakukan sepenuhnya di perangkat Flutter menggunakan `print_bluetooth_thermal` dan `esc_pos_utils_plus`. Jangan pernah membuat endpoint PDF/struk di backend Go.
   - Tangani permission runtime Android 12+ (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `ACCESS_FINE_LOCATION`) sebelum memindai printer.
2. **Dynamic Paper Width Engine:**
   - Simpan pengaturan lokal `paper_width_mm` di `SharedPreferences` dengan opsi `58` (`maxCols = 32`) dan `80` (`maxCols = 48`).
   - Buat class `ReceiptFormatter(int maxCols)` untuk merender garis pemisah (`'-' * maxCols`), header rata tengah, dan baris kiri-kanan (`label` di kiri, `Rp ...` rata kanan tanpa terpotong).
3. **Alur Cetak & Cadangan:**
   - Simpan MAC Address printer terakhir yang terhubung agar saat transaksi berhasil disimpan, aplikasi otomatis menyambung dan mencetak struk (bisa dimatikan lewat toggle *Auto-Print*).
   - Sediakan tombol **Cetak Ulang** dan **Bagikan Struk (Gambar PNG)** di halaman detail kwitansi.