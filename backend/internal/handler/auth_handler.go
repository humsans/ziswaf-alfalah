package handler

import (
	"context"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/humsans/ziswaf-alfalah/backend/internal/middleware"
	"golang.org/x/crypto/bcrypt"
)

type AuthUserReader interface {
	FindByEmail(ctx context.Context, email string) (*domain.User, error)
	FindByID(ctx context.Context, id uuid.UUID) (*domain.User, error)
}

type AuthHandler struct {
	users     AuthUserReader
	jwtSecret []byte
}

func NewAuthHandler(users AuthUserReader, jwtSecret string) *AuthHandler {
	return &AuthHandler{
		users:     users,
		jwtSecret: []byte(jwtSecret),
	}
}

type loginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type loginResponse struct {
	Token     string       `json:"token"`
	ExpiresAt time.Time    `json:"expires_at"`
	User      *domain.User `json:"user"`
}

func (h *AuthHandler) Login(w http.ResponseWriter, r *http.Request) {
	var req loginRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}

	req.Email = strings.ToLower(strings.TrimSpace(req.Email))
	if req.Email == "" || req.Password == "" {
		writeError(w, http.StatusBadRequest, "email dan password wajib diisi")
		return
	}

	user, err := h.users.FindByEmail(r.Context(), req.Email)
	if err != nil {
		if errors.Is(err, domain.ErrNotFound) {
			writeError(w, http.StatusUnauthorized, "email atau password salah")
			return
		}
		handleDomainError(w, err)
		return
	}

	if !user.IsActive {
		writeError(w, http.StatusForbidden, "akun tidak aktif, hubungi ADMIN")
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)); err != nil {
		writeError(w, http.StatusUnauthorized, "email atau password salah")
		return
	}

	now := time.Now()
	expiresAt := now.Add(24 * time.Hour)
	claims := middleware.AuthClaims{
		UserID: user.ID,
		Email:  user.Email,
		Nama:   user.Nama,
		Role:   user.Role,
		RegisteredClaims: jwt.RegisteredClaims{
			Subject:   user.ID.String(),
			IssuedAt:  jwt.NewNumericDate(now),
			ExpiresAt: jwt.NewNumericDate(expiresAt),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	signed, err := token.SignedString(h.jwtSecret)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "gagal menerbitkan token")
		return
	}

	writeJSON(w, http.StatusOK, loginResponse{
		Token:     signed,
		ExpiresAt: expiresAt,
		User:      user,
	})
}

func (h *AuthHandler) Me(w http.ResponseWriter, r *http.Request) {
	claims, ok := getAuthClaims(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "token tidak valid")
		return
	}

	user, err := h.users.FindByID(r.Context(), claims.UserID)
	if err != nil {
		if errors.Is(err, domain.ErrNotFound) {
			writeError(w, http.StatusUnauthorized, "pengguna tidak ditemukan")
			return
		}
		handleDomainError(w, err)
		return
	}

	if !user.IsActive {
		writeError(w, http.StatusForbidden, "akun tidak aktif")
		return
	}

	writeJSON(w, http.StatusOK, user)
}
