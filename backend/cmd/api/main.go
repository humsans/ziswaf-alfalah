package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"
	chimw "github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/humsans/ziswaf-alfalah/backend/internal/config"
	"github.com/humsans/ziswaf-alfalah/backend/internal/handler"
	"github.com/humsans/ziswaf-alfalah/backend/internal/middleware"
	"github.com/humsans/ziswaf-alfalah/backend/internal/repository"
	"github.com/humsans/ziswaf-alfalah/backend/migrations"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

func main() {
	cfg := config.Load()
	ctx := context.Background()

	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("gagal koneksi database: %v", err)
	}
	defer pool.Close()

	if err := pool.Ping(ctx); err != nil {
		log.Fatalf("gagal ping database: %v", err)
	}

	// Jalankan migrasi otomatis saat startup dari package migrations
	if err := migrations.Run(ctx, pool); err != nil {
		log.Fatalf("gagal menjalankan migrasi: %v", err)
	}
	seedDefaultAdmin(ctx, pool)

	userRepo := repository.NewUserRepo(pool)
	tarifRepo := repository.NewTarifRepo(pool)
	transaksiRepo := repository.NewTransaksiRepo(pool)
	rekapRepo := repository.NewRekapRepo(pool)

	authHandler := handler.NewAuthHandler(userRepo, cfg.JWTSecret)
	userHandler := handler.NewUserHandler(userRepo)
	tarifHandler := handler.NewTarifHandler(tarifRepo)
	transaksiHandler := handler.NewTransaksiHandler(transaksiRepo)
	uploadHandler := handler.NewUploadHandler(cfg.UploadDir)
	rekapHandler := handler.NewRekapHandler(rekapRepo)

	r := chi.NewRouter()
	r.Use(chimw.RequestID, chimw.RealIP, chimw.Logger, chimw.Recoverer)
	r.Use(chimw.Timeout(30 * time.Second))
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   []string{"*"},
		AllowedMethods:   []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type"},
		AllowCredentials: false,
		MaxAge:           300,
	}))

	r.Get("/api/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"status":"ok"}`))
	})

	// Public auth routes
	r.Post("/api/auth/login", authHandler.Login)

	// Protected routes
	r.Group(func(pr chi.Router) {
		pr.Use(middleware.JWTAuth(cfg.JWTSecret))

		// Umum (ADMIN & PETUGAS)
		pr.Get("/api/auth/me", authHandler.Me)
		pr.Get("/api/tarif-acuan", tarifHandler.Get)
		pr.Post("/api/transaksi", transaksiHandler.Create)
		pr.Get("/api/transaksi", transaksiHandler.List)
		pr.Get("/api/transaksi/{id}", transaksiHandler.GetByID)
		pr.Post("/api/uploads/bukti-bayar", uploadHandler.UploadBukti)
		pr.Get("/api/rekap/summary", rekapHandler.Summary)
		pr.Get("/api/rekap/harian", rekapHandler.Harian)
		pr.Get("/api/rekap/per-rt", rekapHandler.PerRT)
		pr.Get("/api/rekap/petugas", rekapHandler.Petugas)

		// Khusus ADMIN
		pr.Group(func(ar chi.Router) {
			ar.Use(middleware.RequireAdmin)
			ar.Put("/api/tarif-acuan", tarifHandler.Update)
			ar.Put("/api/transaksi/{id}", transaksiHandler.Update)
			ar.Delete("/api/transaksi/{id}", transaksiHandler.Delete)
			ar.Get("/api/users", userHandler.List)
			ar.Post("/api/users", userHandler.Create)
			ar.Patch("/api/users/{id}/status", userHandler.UpdateStatus)
		})
	})

	srv := &http.Server{
		Addr:              ":" + cfg.AppPort,
		Handler:           r,
		ReadHeaderTimeout: 10 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	go func() {
		log.Printf("ZISWAF API berjalan di port :%s [%s]", cfg.AppPort, cfg.AppEnv)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("gagal menjalankan server HTTP: %v", err)
		}
	}()

	<-quit
	log.Println("Menghentikan ZISWAF API dengan aman...")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		log.Printf("gagal shutdown server dengan aman: %v", err)
	}
}

func seedDefaultAdmin(ctx context.Context, pool *pgxpool.Pool) {
	var count int
	if err := pool.QueryRow(ctx, "SELECT COUNT(*) FROM users").Scan(&count); err != nil {
		log.Printf("gagal memeriksa jumlah users untuk seed: %v", err)
		return
	}
	if count > 0 {
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte("admin12345"), bcrypt.DefaultCost)
	if err != nil {
		log.Printf("gagal membuat hash password admin default: %v", err)
		return
	}
	if _, err := pool.Exec(ctx,
		"INSERT INTO users (email, nama, password_hash, role) VALUES ($1, $2, $3, 'ADMIN')",
		"admin@alfalah.local", "Admin DKM Al Falah", string(hash),
	); err != nil {
		log.Printf("gagal menyimpan admin default: %v", err)
		return
	}
	log.Println("Seed user default dibuat: admin@alfalah.local / admin12345")
}
