package handler

import (
	"context"
	"net/http"
	"strings"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"golang.org/x/crypto/bcrypt"
)

type UserStore interface {
	List(ctx context.Context) ([]domain.User, error)
	Create(ctx context.Context, email, nama, passwordHash, role string) (*domain.User, error)
	UpdateStatus(ctx context.Context, id uuid.UUID, isActive bool) (*domain.User, error)
}

type UserHandler struct {
	users UserStore
}

func NewUserHandler(users UserStore) *UserHandler {
	return &UserHandler{users: users}
}

type createUserRequest struct {
	Email    string `json:"email"`
	Nama     string `json:"nama"`
	Password string `json:"password"`
	Role     string `json:"role"`
}

type updateUserStatusRequest struct {
	IsActive *bool `json:"is_active"`
}

func (h *UserHandler) List(w http.ResponseWriter, r *http.Request) {
	users, err := h.users.List(r.Context())
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"data": users})
}

func (h *UserHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createUserRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}

	req.Email = strings.ToLower(strings.TrimSpace(req.Email))
	req.Nama = strings.TrimSpace(req.Nama)
	req.Role = strings.ToUpper(strings.TrimSpace(req.Role))
	if req.Role == "" {
		req.Role = domain.RolePetugas
	}

	if req.Email == "" || !strings.Contains(req.Email, "@") {
		writeError(w, http.StatusBadRequest, "format email tidak valid")
		return
	}
	if req.Nama == "" {
		writeError(w, http.StatusBadRequest, "nama wajib diisi")
		return
	}
	if len(req.Password) < 6 {
		writeError(w, http.StatusBadRequest, "password minimal 6 karakter")
		return
	}
	if !domain.IsValidRole(req.Role) {
		writeError(w, http.StatusBadRequest, "role harus ADMIN atau PETUGAS")
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "gagal mengenkripsi password")
		return
	}

	user, err := h.users.Create(r.Context(), req.Email, req.Nama, string(hash), req.Role)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusCreated, user)
}

func (h *UserHandler) UpdateStatus(w http.ResponseWriter, r *http.Request) {
	idStr := chi.URLParam(r, "id")
	targetID, err := uuid.Parse(idStr)
	if err != nil {
		writeError(w, http.StatusBadRequest, "ID pengguna tidak valid")
		return
	}

	var req updateUserStatusRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}
	if req.IsActive == nil {
		writeError(w, http.StatusBadRequest, "field is_active wajib diisi")
		return
	}

	if claims, ok := getAuthClaims(r); ok && claims.UserID == targetID && !*req.IsActive {
		writeError(w, http.StatusBadRequest, "tidak dapat menonaktifkan akun sendiri")
		return
	}

	user, err := h.users.UpdateStatus(r.Context(), targetID, *req.IsActive)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusOK, user)
}
