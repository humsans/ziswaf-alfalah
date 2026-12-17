package handler

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"

	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/humsans/ziswaf-alfalah/backend/internal/middleware"
)

const maxJSONBodyBytes = 1 << 20 // 1 MB

func writeJSON(w http.ResponseWriter, status int, payload any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(payload)
}

func writeError(w http.ResponseWriter, status int, message string) {
	writeJSON(w, status, map[string]string{"error": message})
}

func decodeJSON(w http.ResponseWriter, r *http.Request, dst any) error {
	r.Body = http.MaxBytesReader(w, r.Body, maxJSONBodyBytes)
	dec := json.NewDecoder(r.Body)
	if err := dec.Decode(dst); err != nil {
		if errors.Is(err, io.EOF) {
			return &domain.ValidationError{Message: "body request tidak boleh kosong"}
		}
		return &domain.ValidationError{Message: "format JSON tidak valid"}
	}
	return nil
}

func getAuthClaims(r *http.Request) (*middleware.AuthClaims, bool) {
	claims, ok := r.Context().Value(middleware.UserContextKey).(*middleware.AuthClaims)
	return claims, ok && claims != nil
}

func handleDomainError(w http.ResponseWriter, err error) {
	var validationErr *domain.ValidationError
	switch {
	case errors.As(err, &validationErr):
		writeError(w, http.StatusBadRequest, validationErr.Error())
	case errors.Is(err, domain.ErrInvalidInput):
		writeError(w, http.StatusBadRequest, err.Error())
	case errors.Is(err, domain.ErrNotFound):
		writeError(w, http.StatusNotFound, err.Error())
	case errors.Is(err, domain.ErrConflict):
		writeError(w, http.StatusConflict, err.Error())
	case errors.Is(err, domain.ErrUnauthorized):
		writeError(w, http.StatusUnauthorized, err.Error())
	case errors.Is(err, domain.ErrForbidden):
		writeError(w, http.StatusForbidden, err.Error())
	default:
		writeError(w, http.StatusInternalServerError, "terjadi kesalahan pada server")
	}
}
