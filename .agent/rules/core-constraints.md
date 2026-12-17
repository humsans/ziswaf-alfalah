---
trigger: always_on
---
# Core Architecture & Constraints - ZISWAF Masjid Al Falah

1. **Alpine-Only Docker & Memory Caps:**
   - Gunakan base image `-alpine` (`golang:1.26-alpine`, `alpine:3.24`, `postgres:18-alpine`, `nginx:alpine`).
   - Wajib menyertakan batas memori (`deploy.resources.limits.memory`) pada setiap service di `docker-compose.yml` agar aman di VPS 2 GB RAM (idle ~1,4 GB).
   - Proses `docker build` dan `npm run build` dijalankan di GitHub Actions, dilarang build di server VPS target.
2. **Presisi Keuangan & Takaran Beras:**
   - Gunakan tipe `NUMERIC(15,2)` di PostgreSQL dan `github.com/shopspring/decimal` di Go untuk seluruh nominal rupiah.
   - Gunakan `NUMERIC(8,2)` untuk berat beras (`kg`). Dilarang keras memakai `float32`/`float64` untuk perhitungan uang.
3. **Penomoran Kwitansi Atomik per Wilayah:**
   - Format `kode_transaksi`: `<TempatTinggal>-<0001>` (contoh: `RT 01-0001` s.d. `RT 12-0001`, dan `UMUM-0001`).
   - Generate `nomor_urut` di dalam transaksi PostgreSQL menggunakan `SELECT ... FOR UPDATE` pada baris wilayah terkait agar tidak pernah bentrok saat 15 petugas menyimpan bersamaan.
4. **RBAC Ketat di Backend:**
   - Validasi role (`ADMIN` vs `PETUGAS`) pada middleware JWT Go, bukan sekadar menyembunyikan tombol di UI.
   - `PETUGAS` hanya boleh membuat transaksi baru (`POST`), melihat data/rekap (`GET`), dan mencetak ulang struk. `PUT`, `PATCH`, dan `DELETE` transaksi hanya boleh dilakukan oleh `ADMIN` dan wajib tercatat di `audit_logs`.
5. **Scope Antarmuka:**
   - `mobile/` dirancang mobile-first untuk kecepatan input petugas di posko zakat.
   - `web/` dioptimalkan untuk layar desktop/laptop pengurus dan bendahara masjid.