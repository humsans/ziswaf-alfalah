package repository

import (
	"context"
	"encoding/json"
	"fmt"

	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/shopspring/decimal"
)

type TransaksiRepo struct {
	db *pgxpool.Pool
}

func NewTransaksiRepo(db *pgxpool.Pool) *TransaksiRepo {
	return &TransaksiRepo{db: db}
}

func (r *TransaksiRepo) Create(ctx context.Context, petugasID uuid.UUID, req domain.CreateTransaksiRequest) (*domain.Transaksi, error) {
	totalUang := req.NominalFitrahUang.
		Add(req.NominalMaal).
		Add(req.NominalInfaq).
		Add(req.NominalWakaf).
		Add(req.NominalFidyah)

	if totalUang.Equal(decimal.Zero) && req.BeratFitrahBerasKg.Equal(decimal.Zero) {
		return nil, fmt.Errorf("minimal harus ada nominal uang atau berat beras zakat")
	}
	if !req.NominalTunai.Add(req.NominalTransfer).Equal(totalUang) {
		return nil, fmt.Errorf("jumlah tunai + transfer harus sama dengan total nominal uang")
	}

	tx, err := r.db.Begin(ctx)
	if err != nil {
		return nil, err
	}
	defer tx.Rollback(ctx)

	// Kunci baris wilayah_counter agar 15 petugas konkuren tidak mendapat nomor urut ganda
	var nextNomor int
	err = tx.QueryRow(ctx, `
		UPDATE wilayah_counter
		SET last_nomor = last_nomor + 1
		WHERE tempat_tinggal = $1
		RETURNING last_nomor
	`, req.TempatTinggal).Scan(&nextNomor)
	if err != nil {
		return nil, fmt.Errorf("wilayah tidak valid: %w", err)
	}

	kodeTransaksi := fmt.Sprintf("%s-%04d", req.TempatTinggal, nextNomor)
	pilihanJSON, _ := json.Marshal(req.PilihanZISWAF)
	fitrahNamesJSON, _ := json.Marshal(req.NamaMuzakkiFitrah)
	fidyahNamesJSON, _ := json.Marshal(req.NamaMuzakkiFidyah)

	var res domain.Transaksi
	err = tx.QueryRow(ctx, `
		INSERT INTO transaksi (
			nomor_urut, kode_transaksi, tempat_tinggal, nama_muzakki_perwakilan,
			pilihan_ziswaf, jumlah_jiwa_fitrah, nama_muzakki_fitrah,
			nominal_fitrah_uang, berat_fitrah_beras_kg,
			nominal_maal, nominal_infaq, nominal_wakaf,
			nama_muzakki_fidyah, jumlah_hari_fidyah, nominal_fidyah,
			total_nominal_uang, metode_pembayaran, nominal_tunai, nominal_transfer,
			bukti_bayar_path, petugas_id
		) VALUES (
			$1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21
		)
		RETURNING id, tanggal_transaksi
	`,
		nextNomor, kodeTransaksi, req.TempatTinggal, req.NamaMuzakkiPerwakilan,
		pilihanJSON, req.JumlahJiwaFitrah, fitrahNamesJSON,
		req.NominalFitrahUang, req.BeratFitrahBerasKg,
		req.NominalMaal, req.NominalInfaq, req.NominalWakaf,
		fidyahNamesJSON, req.JumlahHariFidyah, req.NominalFidyah,
		totalUang, req.MetodePembayaran, req.NominalTunai, req.NominalTransfer,
		req.BuktiBayarPath, petugasID,
	).Scan(&res.ID, &res.TanggalTransaksi)
	if err != nil {
		return nil, err
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, err
	}

	res.NomorUrut = nextNomor
	res.KodeTransaksi = kodeTransaksi
	res.TempatTinggal = req.TempatTinggal
	res.NamaMuzakkiPerwakilan = req.NamaMuzakkiPerwakilan
	res.PilihanZISWAF = req.PilihanZISWAF
	res.JumlahJiwaFitrah = req.JumlahJiwaFitrah
	res.NamaMuzakkiFitrah = req.NamaMuzakkiFitrah
	res.NominalFitrahUang = req.NominalFitrahUang
	res.BeratFitrahBerasKg = req.BeratFitrahBerasKg
	res.NominalMaal = req.NominalMaal
	res.NominalInfaq = req.NominalInfaq
	res.NominalWakaf = req.NominalWakaf
	res.NamaMuzakkiFidyah = req.NamaMuzakkiFidyah
	res.JumlahHariFidyah = req.JumlahHariFidyah
	res.NominalFidyah = req.NominalFidyah
	res.TotalNominalUang = totalUang
	res.MetodePembayaran = req.MetodePembayaran
	res.NominalTunai = req.NominalTunai
	res.NominalTransfer = req.NominalTransfer
	res.BuktiBayarPath = req.BuktiBayarPath
	res.PetugasID = petugasID

	return &res, nil
}
