package repository

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type TransaksiRepo struct {
	db *pgxpool.Pool
}

func NewTransaksiRepo(db *pgxpool.Pool) *TransaksiRepo {
	return &TransaksiRepo{db: db}
}

func (r *TransaksiRepo) Create(ctx context.Context, petugasID uuid.UUID, req domain.CreateTransaksiRequest) (*domain.Transaksi, error) {
	totalUang, err := domain.ValidateAndCalculate(&req)
	if err != nil {
		return nil, err
	}

	tx, err := r.db.Begin(ctx)
	if err != nil {
		return nil, fmt.Errorf("begin transaksi tx: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	// Kunci baris wilayah_counter dengan SELECT ... FOR UPDATE agar 15 petugas konkuren tidak mendapat nomor urut ganda.
	var lastNomor int
	err = tx.QueryRow(ctx, `
		SELECT last_nomor
		FROM wilayah_counter
		WHERE tempat_tinggal = $1
		FOR UPDATE
	`, req.TempatTinggal).Scan(&lastNomor)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, &domain.ValidationError{Field: "tempat_tinggal", Message: "wilayah tidak valid"}
		}
		return nil, fmt.Errorf("lock wilayah_counter: %w", err)
	}

	nextNomor := lastNomor + 1
	if _, err := tx.Exec(ctx, `
		UPDATE wilayah_counter
		SET last_nomor = $1
		WHERE tempat_tinggal = $2
	`, nextNomor, req.TempatTinggal); err != nil {
		return nil, fmt.Errorf("update wilayah_counter: %w", err)
	}

	kodeTransaksi := fmt.Sprintf("%s-%04d", req.TempatTinggal, nextNomor)
	pilihanJSON, err := json.Marshal(req.PilihanZISWAF)
	if err != nil {
		return nil, fmt.Errorf("marshal pilihan_ziswaf: %w", err)
	}
	fitrahNamesJSON, err := json.Marshal(req.NamaMuzakkiFitrah)
	if err != nil {
		return nil, fmt.Errorf("marshal nama_muzakki_fitrah: %w", err)
	}
	fidyahNamesJSON, err := json.Marshal(req.NamaMuzakkiFidyah)
	if err != nil {
		return nil, fmt.Errorf("marshal nama_muzakki_fidyah: %w", err)
	}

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
		return nil, fmt.Errorf("insert transaksi: %w", err)
	}

	var namaPetugas string
	if err := tx.QueryRow(ctx, `SELECT nama FROM users WHERE id = $1`, petugasID).Scan(&namaPetugas); err == nil {
		res.NamaPetugas = namaPetugas
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("commit transaksi tx: %w", err)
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

const selectTransaksiColumns = `
	t.id,
	t.nomor_urut,
	t.kode_transaksi,
	t.tanggal_transaksi,
	t.tempat_tinggal,
	t.nama_muzakki_perwakilan,
	t.pilihan_ziswaf,
	t.jumlah_jiwa_fitrah,
	t.nama_muzakki_fitrah,
	t.nominal_fitrah_uang::text,
	t.berat_fitrah_beras_kg::text,
	t.nominal_maal::text,
	t.nominal_infaq::text,
	t.nominal_wakaf::text,
	t.nama_muzakki_fidyah,
	t.jumlah_hari_fidyah,
	t.nominal_fidyah::text,
	t.total_nominal_uang::text,
	t.metode_pembayaran,
	t.nominal_tunai::text,
	t.nominal_transfer::text,
	t.bukti_bayar_path,
	t.petugas_id,
	COALESCE(u.nama, '')
`

type rowScanner interface {
	Scan(dest ...any) error
}

func scanTransaksi(s rowScanner) (*domain.Transaksi, error) {
	var (
		t               domain.Transaksi
		pilihanJSON     []byte
		fitrahNamesJSON []byte
		fidyahNamesJSON []byte
	)
	err := s.Scan(
		&t.ID,
		&t.NomorUrut,
		&t.KodeTransaksi,
		&t.TanggalTransaksi,
		&t.TempatTinggal,
		&t.NamaMuzakkiPerwakilan,
		&pilihanJSON,
		&t.JumlahJiwaFitrah,
		&fitrahNamesJSON,
		&t.NominalFitrahUang,
		&t.BeratFitrahBerasKg,
		&t.NominalMaal,
		&t.NominalInfaq,
		&t.NominalWakaf,
		&fidyahNamesJSON,
		&t.JumlahHariFidyah,
		&t.NominalFidyah,
		&t.TotalNominalUang,
		&t.MetodePembayaran,
		&t.NominalTunai,
		&t.NominalTransfer,
		&t.BuktiBayarPath,
		&t.PetugasID,
		&t.NamaPetugas,
	)
	if err != nil {
		return nil, err
	}

	t.PilihanZISWAF = []string{}
	t.NamaMuzakkiFitrah = []string{}
	t.NamaMuzakkiFidyah = []string{}

	if len(pilihanJSON) > 0 {
		_ = json.Unmarshal(pilihanJSON, &t.PilihanZISWAF)
	}
	if len(fitrahNamesJSON) > 0 {
		_ = json.Unmarshal(fitrahNamesJSON, &t.NamaMuzakkiFitrah)
	}
	if len(fidyahNamesJSON) > 0 {
		_ = json.Unmarshal(fidyahNamesJSON, &t.NamaMuzakkiFidyah)
	}
	return &t, nil
}

func (r *TransaksiRepo) GetByID(ctx context.Context, id uuid.UUID) (*domain.Transaksi, error) {
	row := r.db.QueryRow(ctx, `
		SELECT `+selectTransaksiColumns+`
		FROM transaksi t
		LEFT JOIN users u ON u.id = t.petugas_id
		WHERE t.id = $1
	`, id)
	t, err := scanTransaksi(row)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, domain.ErrNotFound
		}
		return nil, fmt.Errorf("get transaksi by id: %w", err)
	}
	return t, nil
}

func (r *TransaksiRepo) List(ctx context.Context, filter domain.TransaksiFilter) (*domain.TransaksiListResponse, error) {
	page := filter.Page
	if page < 1 {
		page = 1
	}
	limit := filter.Limit
	if limit <= 0 {
		limit = 20
	}
	if limit > 100 {
		limit = 100
	}

	conditions := make([]string, 0, 6)
	args := make([]any, 0, 8)
	argIdx := 1

	if filter.Tanggal != "" {
		dayStart, err := time.ParseInLocation("2006-01-02", filter.Tanggal, domain.WIBLocation)
		if err != nil {
			return nil, &domain.ValidationError{Field: "tanggal", Message: "format tanggal harus YYYY-MM-DD"}
		}
		dayEnd := dayStart.AddDate(0, 0, 1)
		conditions = append(conditions, fmt.Sprintf("t.tanggal_transaksi >= $%d AND t.tanggal_transaksi < $%d", argIdx, argIdx+1))
		args = append(args, dayStart, dayEnd)
		argIdx += 2
	}

	if filter.TempatTinggal != "" {
		conditions = append(conditions, fmt.Sprintf("t.tempat_tinggal = $%d", argIdx))
		args = append(args, filter.TempatTinggal)
		argIdx++
	}

	if filter.MetodePembayaran != "" {
		conditions = append(conditions, fmt.Sprintf("t.metode_pembayaran = $%d", argIdx))
		args = append(args, strings.ToUpper(filter.MetodePembayaran))
		argIdx++
	}

	if filter.PetugasID != nil {
		conditions = append(conditions, fmt.Sprintf("t.petugas_id = $%d", argIdx))
		args = append(args, *filter.PetugasID)
		argIdx++
	}

	if s := strings.TrimSpace(filter.Search); s != "" {
		pattern := "%" + s + "%"
		conditions = append(conditions, fmt.Sprintf(
			"(t.kode_transaksi ILIKE $%d OR t.nama_muzakki_perwakilan ILIKE $%d OR t.nama_muzakki_fitrah::text ILIKE $%d OR t.nama_muzakki_fidyah::text ILIKE $%d)",
			argIdx, argIdx, argIdx, argIdx,
		))
		args = append(args, pattern)
		argIdx++
	}

	whereClause := ""
	if len(conditions) > 0 {
		whereClause = "WHERE " + strings.Join(conditions, " AND ")
	}

	var total int64
	countQuery := fmt.Sprintf("SELECT COUNT(*) FROM transaksi t %s", whereClause)
	if err := r.db.QueryRow(ctx, countQuery, args...).Scan(&total); err != nil {
		return nil, fmt.Errorf("count transaksi: %w", err)
	}

	offset := (page - 1) * limit
	dataQuery := fmt.Sprintf(`
		SELECT %s
		FROM transaksi t
		LEFT JOIN users u ON u.id = t.petugas_id
		%s
		ORDER BY t.tanggal_transaksi DESC, t.nomor_urut DESC
		LIMIT $%d OFFSET $%d
	`, selectTransaksiColumns, whereClause, argIdx, argIdx+1)
	dataArgs := append(args, limit, offset)

	rows, err := r.db.Query(ctx, dataQuery, dataArgs...)
	if err != nil {
		return nil, fmt.Errorf("list transaksi: %w", err)
	}
	defer rows.Close()

	items := make([]domain.Transaksi, 0, limit)
	for rows.Next() {
		item, err := scanTransaksi(rows)
		if err != nil {
			return nil, fmt.Errorf("scan transaksi: %w", err)
		}
		items = append(items, *item)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterate transaksi: %w", err)
	}

	totalPages := 0
	if total > 0 {
		totalPages = int(math.Ceil(float64(total) / float64(limit)))
	}

	return &domain.TransaksiListResponse{
		Data:       items,
		Total:      total,
		Page:       page,
		Limit:      limit,
		TotalPages: totalPages,
	}, nil
}

func (r *TransaksiRepo) Update(ctx context.Context, id, actorID uuid.UUID, req domain.CreateTransaksiRequest) (*domain.Transaksi, error) {
	tx, err := r.db.Begin(ctx)
	if err != nil {
		return nil, fmt.Errorf("begin update transaksi tx: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	beforeRow := tx.QueryRow(ctx, `
		SELECT `+selectTransaksiColumns+`
		FROM transaksi t
		LEFT JOIN users u ON u.id = t.petugas_id
		WHERE t.id = $1
		FOR UPDATE OF t
	`, id)
	before, err := scanTransaksi(beforeRow)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, domain.ErrNotFound
		}
		return nil, fmt.Errorf("lock transaksi for update: %w", err)
	}

	// Pertahankan tempat_tinggal lama jika kosong agar nomor kwitansi tetap konsisten.
	if strings.TrimSpace(req.TempatTinggal) == "" {
		req.TempatTinggal = before.TempatTinggal
	}

	totalUang, err := domain.ValidateAndCalculate(&req)
	if err != nil {
		return nil, err
	}

	pilihanJSON, err := json.Marshal(req.PilihanZISWAF)
	if err != nil {
		return nil, fmt.Errorf("marshal pilihan_ziswaf: %w", err)
	}
	fitrahNamesJSON, err := json.Marshal(req.NamaMuzakkiFitrah)
	if err != nil {
		return nil, fmt.Errorf("marshal nama_muzakki_fitrah: %w", err)
	}
	fidyahNamesJSON, err := json.Marshal(req.NamaMuzakkiFidyah)
	if err != nil {
		return nil, fmt.Errorf("marshal nama_muzakki_fidyah: %w", err)
	}

	if _, err := tx.Exec(ctx, `
		UPDATE transaksi
		SET
			nama_muzakki_perwakilan = $2,
			pilihan_ziswaf = $3,
			jumlah_jiwa_fitrah = $4,
			nama_muzakki_fitrah = $5,
			nominal_fitrah_uang = $6,
			berat_fitrah_beras_kg = $7,
			nominal_maal = $8,
			nominal_infaq = $9,
			nominal_wakaf = $10,
			nama_muzakki_fidyah = $11,
			jumlah_hari_fidyah = $12,
			nominal_fidyah = $13,
			total_nominal_uang = $14,
			metode_pembayaran = $15,
			nominal_tunai = $16,
			nominal_transfer = $17,
			bukti_bayar_path = $18,
			updated_at = NOW()
		WHERE id = $1
	`,
		id,
		req.NamaMuzakkiPerwakilan,
		pilihanJSON,
		req.JumlahJiwaFitrah,
		fitrahNamesJSON,
		req.NominalFitrahUang,
		req.BeratFitrahBerasKg,
		req.NominalMaal,
		req.NominalInfaq,
		req.NominalWakaf,
		fidyahNamesJSON,
		req.JumlahHariFidyah,
		req.NominalFidyah,
		totalUang,
		req.MetodePembayaran,
		req.NominalTunai,
		req.NominalTransfer,
		req.BuktiBayarPath,
	); err != nil {
		return nil, fmt.Errorf("update transaksi: %w", err)
	}

	afterRow := tx.QueryRow(ctx, `
		SELECT `+selectTransaksiColumns+`
		FROM transaksi t
		LEFT JOIN users u ON u.id = t.petugas_id
		WHERE t.id = $1
	`, id)
	after, err := scanTransaksi(afterRow)
	if err != nil {
		return nil, fmt.Errorf("fetch updated transaksi: %w", err)
	}

	beforeJSON, err := json.Marshal(before)
	if err != nil {
		return nil, fmt.Errorf("marshal audit before: %w", err)
	}
	afterJSON, err := json.Marshal(after)
	if err != nil {
		return nil, fmt.Errorf("marshal audit after: %w", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO audit_logs (table_name, record_id, action, actor_id, alasan, data_before, data_after)
		VALUES ('transaksi', $1, 'UPDATE', $2, $3, $4, $5)
	`, id, actorID, strings.TrimSpace(req.Alasan), beforeJSON, afterJSON); err != nil {
		return nil, fmt.Errorf("insert audit_log update: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("commit update transaksi tx: %w", err)
	}

	return after, nil
}

func (r *TransaksiRepo) Delete(ctx context.Context, id, actorID uuid.UUID, alasan string) error {
	tx, err := r.db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin delete transaksi tx: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	beforeRow := tx.QueryRow(ctx, `
		SELECT `+selectTransaksiColumns+`
		FROM transaksi t
		LEFT JOIN users u ON u.id = t.petugas_id
		WHERE t.id = $1
		FOR UPDATE OF t
	`, id)
	before, err := scanTransaksi(beforeRow)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.ErrNotFound
		}
		return fmt.Errorf("lock transaksi for delete: %w", err)
	}

	if _, err := tx.Exec(ctx, `DELETE FROM transaksi WHERE id = $1`, id); err != nil {
		return fmt.Errorf("delete transaksi: %w", err)
	}

	beforeJSON, err := json.Marshal(before)
	if err != nil {
		return fmt.Errorf("marshal audit before delete: %w", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO audit_logs (table_name, record_id, action, actor_id, alasan, data_before, data_after)
		VALUES ('transaksi', $1, 'DELETE', $2, $3, $4, NULL)
	`, id, actorID, strings.TrimSpace(alasan), beforeJSON); err != nil {
		return fmt.Errorf("insert audit_log delete: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("commit delete transaksi tx: %w", err)
	}

	return nil
}
