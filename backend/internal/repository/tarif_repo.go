package repository

import (
	"context"
	"errors"
	"fmt"

	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/shopspring/decimal"
)

type TarifRepo struct {
	db *pgxpool.Pool
}

func NewTarifRepo(db *pgxpool.Pool) *TarifRepo {
	return &TarifRepo{db: db}
}

func (r *TarifRepo) Get(ctx context.Context) (*domain.TarifAcuan, error) {
	var t domain.TarifAcuan
	err := r.db.QueryRow(ctx, `
		SELECT
			id,
			fitrah_uang_per_jiwa::text,
			fitrah_beras_per_jiwa_kg::text,
			fidyah_uang_per_hari::text,
			updated_at
		FROM tarif_acuan
		WHERE id = 1
	`).Scan(&t.ID, &t.FitrahUangPerJiwa, &t.FitrahBerasPerJiwa, &t.FidyahUangPerHari, &t.UpdatedAt)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, domain.ErrNotFound
		}
		return nil, fmt.Errorf("get tarif acuan: %w", err)
	}
	return &t, nil
}

func (r *TarifRepo) Update(
	ctx context.Context,
	fitrahUang decimal.Decimal,
	fitrahBeras decimal.Decimal,
	fidyahUang decimal.Decimal,
) (*domain.TarifAcuan, error) {
	var t domain.TarifAcuan
	err := r.db.QueryRow(ctx, `
		INSERT INTO tarif_acuan (id, fitrah_uang_per_jiwa, fitrah_beras_per_jiwa_kg, fidyah_uang_per_hari, updated_at)
		VALUES (1, $1, $2, $3, NOW())
		ON CONFLICT (id) DO UPDATE SET
			fitrah_uang_per_jiwa = EXCLUDED.fitrah_uang_per_jiwa,
			fitrah_beras_per_jiwa_kg = EXCLUDED.fitrah_beras_per_jiwa_kg,
			fidyah_uang_per_hari = EXCLUDED.fidyah_uang_per_hari,
			updated_at = NOW()
		RETURNING
			id,
			fitrah_uang_per_jiwa::text,
			fitrah_beras_per_jiwa_kg::text,
			fidyah_uang_per_hari::text,
			updated_at
	`, fitrahUang, fitrahBeras, fidyahUang).Scan(
		&t.ID, &t.FitrahUangPerJiwa, &t.FitrahBerasPerJiwa, &t.FidyahUangPerHari, &t.UpdatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("update tarif acuan: %w", err)
	}
	return &t, nil
}
