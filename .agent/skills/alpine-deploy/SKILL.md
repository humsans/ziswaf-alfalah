---
name: alpine-deploy
description: Konfigurasi Docker Compose berbasis image Alpine untuk menjalankan Staging dan Production dalam satu VPS 2 GB RAM beserta Nginx dan GitHub Actions.
---
# Alpine Docker & CI/CD Standards

1. **Isolasi Staging & Production:**
   - Satu container `postgres:18-alpine` (volume dipasang ke `/var/lib/postgresql`) menampung dua database terpisah: `ziswaf_prod` dan `ziswaf_stg`.
   - Service container terpisah untuk API: `api-prod` dan `api-stg` menggunakan image dari GitHub Container Registry (`ghcr.io`).
2. **Routing Nginx (`nginx:alpine`):**
   - Melayani file statis Desktop Web (`/usr/share/nginx/html/prod` dan `/stg`) dengan fallback SPA `try_files $uri $uri/ /index.html;`.
   - Meneruskan trafik `/api/` ke `http://api-prod:3000` atau `http://api-stg:3000`, serta menyajikan file unggahan `/uploads/` dan unduhan APK `/downloads/ziswaf.apk`.
3. **Pipeline CI/CD:**
   - Push ke branch `staging` -> build & push tag `:stg`, deploy ke environment staging.
   - Push/merge ke branch `main` -> build & push tag `:prod`, deploy ke environment production.