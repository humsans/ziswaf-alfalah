package handler

import (
	"context"
	"net/http"
	"strings"

	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
)

type RekapStore interface {
	Summary(ctx context.Context, filter domain.DateRangeFilter) (*domain.RekapSummary, error)
	Harian(ctx context.Context, filter domain.DateRangeFilter) ([]domain.RekapHarianItem, error)
	PerRT(ctx context.Context, filter domain.DateRangeFilter) ([]domain.RekapPerRTItem, error)
	Petugas(ctx context.Context, filter domain.DateRangeFilter) (*domain.RekapPetugasResponse, error)
}

type RekapHandler struct {
	repo RekapStore
}

func NewRekapHandler(repo RekapStore) *RekapHandler {
	return &RekapHandler{repo: repo}
}

func parseDateRangeFilter(r *http.Request) (domain.DateRangeFilter, error) {
	q := r.URL.Query()
	filter := domain.DateRangeFilter{
		Tanggal:   strings.TrimSpace(q.Get("tanggal")),
		StartDate: strings.TrimSpace(q.Get("start_date")),
		EndDate:   strings.TrimSpace(q.Get("end_date")),
	}
	if petugasStr := strings.TrimSpace(q.Get("petugas_id")); petugasStr != "" {
		pid, err := uuid.Parse(petugasStr)
		if err != nil {
			return filter, &domain.ValidationError{Field: "petugas_id", Message: "petugas_id tidak valid"}
		}
		filter.PetugasID = &pid
	}
	return filter, nil
}

func (h *RekapHandler) Summary(w http.ResponseWriter, r *http.Request) {
	filter, err := parseDateRangeFilter(r)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	res, err := h.repo.Summary(r.Context(), filter)
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, res)
}

func (h *RekapHandler) Harian(w http.ResponseWriter, r *http.Request) {
	filter, err := parseDateRangeFilter(r)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	res, err := h.repo.Harian(r.Context(), filter)
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"data": res})
}

func (h *RekapHandler) PerRT(w http.ResponseWriter, r *http.Request) {
	filter, err := parseDateRangeFilter(r)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	res, err := h.repo.PerRT(r.Context(), filter)
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"data": res})
}

func (h *RekapHandler) Petugas(w http.ResponseWriter, r *http.Request) {
	filter, err := parseDateRangeFilter(r)
	if err != nil {
		handleDomainError(w, err)
		return
	}

	res, err := h.repo.Petugas(r.Context(), filter)
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, res)
}
