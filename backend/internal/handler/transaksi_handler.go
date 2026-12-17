package handler

import (
	"context"
	"net/http"
	"strconv"
	"strings"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
)

type TransaksiStore interface {
	Create(ctx context.Context, petugasID uuid.UUID, req domain.CreateTransaksiRequest) (*domain.Transaksi, error)
	GetByID(ctx context.Context, id uuid.UUID) (*domain.Transaksi, error)
	List(ctx context.Context, filter domain.TransaksiFilter) (*domain.TransaksiListResponse, error)
	Update(ctx context.Context, id, actorID uuid.UUID, req domain.CreateTransaksiRequest) (*domain.Transaksi, error)
	Delete(ctx context.Context, id, actorID uuid.UUID, alasan string) error
}

type TransaksiHandler struct {
	repo TransaksiStore
}

func NewTransaksiHandler(repo TransaksiStore) *TransaksiHandler {
	return &TransaksiHandler{repo: repo}
}

func (h *TransaksiHandler) Create(w http.ResponseWriter, r *http.Request) {
	claims, ok := getAuthClaims(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "token tidak valid")
		return
	}

	var req domain.CreateTransaksiRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}

	res, err := h.repo.Create(r.Context(), claims.UserID, req)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusCreated, res)
}

func (h *TransaksiHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "ID transaksi tidak valid")
		return
	}

	res, err := h.repo.GetByID(r.Context(), id)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusOK, res)
}

func (h *TransaksiHandler) List(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	filter := domain.TransaksiFilter{
		Tanggal:          strings.TrimSpace(q.Get("tanggal")),
		TempatTinggal:    strings.TrimSpace(q.Get("tempat_tinggal")),
		MetodePembayaran: strings.ToUpper(strings.TrimSpace(q.Get("metode_pembayaran"))),
		Search:           strings.TrimSpace(q.Get("search")),
		Page:             1,
		Limit:            20,
	}

	if petugasStr := strings.TrimSpace(q.Get("petugas_id")); petugasStr != "" {
		pid, err := uuid.Parse(petugasStr)
		if err != nil {
			writeError(w, http.StatusBadRequest, "petugas_id tidak valid")
			return
		}
		filter.PetugasID = &pid
	}

	if pageStr := strings.TrimSpace(q.Get("page")); pageStr != "" {
		p, err := strconv.Atoi(pageStr)
		if err != nil || p < 1 {
			writeError(w, http.StatusBadRequest, "parameter page harus berupa angka >= 1")
			return
		}
		filter.Page = p
	}

	if limitStr := strings.TrimSpace(q.Get("limit")); limitStr != "" {
		l, err := strconv.Atoi(limitStr)
		if err != nil || l < 1 || l > 100 {
			writeError(w, http.StatusBadRequest, "parameter limit harus antara 1 sampai 100")
			return
		}
		filter.Limit = l
	}

	res, err := h.repo.List(r.Context(), filter)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusOK, res)
}

func (h *TransaksiHandler) Update(w http.ResponseWriter, r *http.Request) {
	claims, ok := getAuthClaims(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "token tidak valid")
		return
	}

	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "ID transaksi tidak valid")
		return
	}

	var req domain.CreateTransaksiRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}

	updated, err := h.repo.Update(r.Context(), id, claims.UserID, req)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusOK, updated)
}

type deleteTransaksiRequest struct {
	Alasan string `json:"alasan"`
}

func (h *TransaksiHandler) Delete(w http.ResponseWriter, r *http.Request) {
	claims, ok := getAuthClaims(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "token tidak valid")
		return
	}

	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "ID transaksi tidak valid")
		return
	}

	alasan := strings.TrimSpace(r.URL.Query().Get("alasan"))
	if r.Body != nil {
		var body deleteTransaksiRequest
		if err := decodeJSON(w, r, &body); err == nil && strings.TrimSpace(body.Alasan) != "" {
			alasan = strings.TrimSpace(body.Alasan)
		}
	}

	if err := h.repo.Delete(r.Context(), id, claims.UserID, alasan); err != nil {
		handleDomainError(w, err)
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{
		"message": "transaksi berhasil dihapus",
	})
}
