package main

import (
	"context"
	_ "embed"
	"log"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	chimw "github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/humsans/ziswaf-alfalah/backend/internal/config"
	"github.com/humsans/ziswaf-alfalah/backend/internal/middleware"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

//go:embed ../../migrations/001_init.sql
var initSQL string

func main() {
	cfg := config.Load()
	ctx := context.Background()

	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("gagal koneksi database: %v", err)
	}
	defer pool.Close()

	// Jalankan migrasi otomatis saat container start
	if _, err := pool.Exec(ctx, initSQL); err != nil {
		log.Fatalf("gagal menjalankan migrasi: %v", err)
	}
	seedDefaultAdmin(ctx, pool)

	r := chi.NewRouter()
	r.Use(chimw.RequestID, chimw.RealIP, chimw.Logger, chimw.Recoverer)
	r.Use(chimw.Timeout(30 * time.Second))
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   []string{"*"},
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type"},
		AllowCredentials: false,
		MaxAge:           300,
	}))

	r.Get("/api/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok"}`))
	})

	// Public auth routes
	// r.Post("/api/auth/login", authHandler.Login)

	// Protected routes
	r.Group(func(pr chi.Router) {
		pr.Use(middleware.JWTAuth(cfg.JWTSecret))

		// Umum (ADMIN & PETUGAS)
		// pr.Get("/api/auth/me", authHandler.Me)
		// pr.Get("/api/tarif-acuan", tarifHandler.Get)
		// pr.Post("/api/transaksi", transaksiHandler.Create)
		// pr.Get("/api/transaksi", transaksiHandler.List)
		// pr.Post("/api/uploads/bukti-bayar", uploadHandler.UploadBukti)
		// pr.Get("/api/rekap/summary", rekapHandler.Summary)
		// pr.Get("/api/rekap/harian", rekapHandler.Harian)
		// pr.Get("/api/rekap/per-rt", rekapHandler.PerRT)
		// pr.Get("/api/rekap/petugas", rekapHandler.Petugas)

		// Khusus ADMIN
		pr.Group(func(ar chi.Router) {
			ar.Use(middleware.RequireAdmin)
			// ar.Put("/api/tarif-acuan", tarifHandler.Update)
			// ar.Put("/api/transaksi/{id}", transaksiHandler.Update)
			// ar.Delete("/api/transaksi/{id}", transaksiHandler.Delete)
			// ar.Get("/api/users", userHandler.List)
			// ar.Post("/api/users", userHandler.Create)
		})
	})

	log.Printf("ZISWAF API berjalan di port :%s [%s]", cfg.AppPort, cfg.AppEnv)
	log.Fatal(http.ListenAndServe(":"+cfg.AppPort, r))
}

func seedDefaultAdmin(ctx context.Context, pool *pgxpool.Pool) {
	var count int
	if err := pool.QueryRow(ctx, "SELECT COUNT(*) FROM users").Scan(&count); err == nil && count == 0 {
		hash, _ := bcrypt.GenerateFromPassword([]byte("admin12345"), bcrypt.DefaultCost)
		_, _ = pool.Exec(ctx,
			"INSERT INTO users (email, nama, password_hash, role) VALUES ($1, $2, $3, 'ADMIN')",
			"admin@alfalah.local", "Admin DKM Al Falah", string(hash),
		)
		log.Println("Seed user default dibuat: admin@alfalah.local / admin12345")
	}
}
