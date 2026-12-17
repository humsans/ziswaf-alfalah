package handler

import (
	"context"
	"net/http"

	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/shopspring/decimal"
)

type TarifStore interface {
	Get(ctx context.Context) (*domain.TarifAcuan, error)
	Update(ctx context.Context, fitrahUang, fitrahBeras, fidyahUang decimal.Decimal) (*domain.TarifAcuan, error)
}

type TarifHandler struct {
	tarif TarifStore
}

func NewTarifHandler(tarif TarifStore) *TarifHandler {
	return &TarifHandler{tarif: tarif}
}

type updateTarifRequest struct {
	FitrahUangPerJiwa  decimal.Decimal `json:"fitrah_uang_per_jiwa"`
	FitrahBerasPerJiwa decimal.Decimal `json:"fitrah_beras_per_jiwa_kg"`
	FidyahUangPerHari  decimal.Decimal `json:"fidyah_uang_per_hari"`
}

func (h *TarifHandler) Get(w http.ResponseWriter, r *http.Request) {
	tarif, err := h.tarif.Get(r.Context())
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, tarif)
}

func (h *TarifHandler) Update(w http.ResponseWriter, r *http.Request) {
	var req updateTarifRequest
	if err := decodeJSON(w, r, &req); err != nil {
		handleDomainError(w, err)
		return
	}

	if !req.FitrahUangPerJiwa.IsPositive() {
		writeError(w, http.StatusBadRequest, "fitrah_uang_per_jiwa harus lebih dari 0")
		return
	}
	if !req.FitrahBerasPerJiwa.IsPositive() {
		writeError(w, http.StatusBadRequest, "fitrah_beras_per_jiwa_kg harus lebih dari 0")
		return
	}
	if !req.FidyahUangPerHari.IsPositive() {
		writeError(w, http.StatusBadRequest, "fidyah_uang_per_hari harus lebih dari 0")
		return
	}

	updated, err := h.tarif.Update(r.Context(), req.FitrahUangPerJiwa, req.FitrahBerasPerJiwa, req.FidyahUangPerHari)
	if err != nil {
		handleDomainError(w, err)
		return
	}
	writeJSON(w, http.StatusOK, updated)
}
