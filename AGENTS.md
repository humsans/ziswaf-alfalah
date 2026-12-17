# AGENTS.md - Sistem Pencatatan ZISWAF Masjid Al Falah Sariasih

## Gambaran Proyek
Aplikasi pencatatan penerimaan ZISWAF (Zakat Fitrah, Zakat Maal, Infaq/Shadaqah, Wakaf, Fidyah) untuk 10-15 petugas lapangan dan pengurus DKM Masjid Al Falah Sariasih, menggantikan sistem AppSheet lama.
- **Prioritas Utama:** Aplikasi Mobile Android (Flutter) dengan cetak struk thermal Bluetooth Classic (58mm & 80mm) serta antrean offline.
- **Pendamping Desktop:** Web App (React + Vite + Tailwind CSS) khusus layar desktop/laptop untuk rekapitulasi bendahara, grafik analitik, manajemen tarif acuan, dan export laporan.
- **Backend & Database:** Go 1.26+ REST API dan PostgreSQL 18 (1 container untuk environment `production` dan `staging`).

## Struktur Monorepo
- `backend/` : REST API Go, migrasi SQL (`backend/migrations/`), dan `Dockerfile` multi-stage Alpine.
- `web/` : Aplikasi web desktop (React + TypeScript + Vite + Tailwind CSS).
- `mobile/` : Aplikasi mobile petugas (Flutter + Riverpod + `print_bluetooth_thermal` + `esc_pos_utils_plus`).
- `deploy/` : Konfigurasi `docker-compose.yml` dan reverse proxy `nginx/`.
- `.agent/rules/` : Aturan arsitektur wajib yang selalu aktif.
- `.agent/skills/` : Panduan domain bisnis ZISWAF, cetak thermal ESC/POS, deployment Alpine, dan best practices stack.

## Aturan Wajib Sebelum Menulis Kode
1. Selalu patuhi `.agent/rules/core-constraints.md`.
2. Baca skill yang relevan di `.agent/skills/` sesuai komponen yang dikerjakan:
   - Domain ZISWAF, tarif acuan, & RBAC -> `ziswaf-domain`
   - Backend Go & arsitektur API -> `golang-patterns`
   - Skema PostgreSQL, locking, & indexing -> `supabase-postgres-best-practices`
   - Desktop Web React & performa dashboard -> `vercel-react-best-practices`
   - Arsitektur Flutter & state management -> `flutter-architecture` dan `flutter-apply-architecture-best-practices`
   - Bluetooth printer & layout struk 58mm/80mm -> `thermal-escpos`
   - Docker Compose Alpine, Nginx, & CI/CD -> `alpine-deploy`
3. Konfigurasi endpoint API di `mobile/` wajib menggunakan `--dart-define=API_BASE_URL` (jangan hardcode URL server).
4. Jangan pernah mengubah file konfigurasi produksi (`.env.prod`) atau menyisipkan skrip patch eksternal untuk memodifikasi kode sumber.

## Perintah Build & Verifikasi Lokal
- **Backend Go:** `cd backend && go test ./... && go build ./...` (cross-compile Linux dijalankan di `backend/Dockerfile`)
- **Desktop Web:** `cd web && npm run build`
- **Mobile Flutter:** `cd mobile && flutter analyze && flutter test`