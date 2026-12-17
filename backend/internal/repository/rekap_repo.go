package repository

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/humsans/ziswaf-alfalah/backend/internal/domain"
	"github.com/jackc/pgx/v5/pgxpool"
)

type RekapRepo struct {
	db *pgxpool.Pool
}

func NewRekapRepo(db *pgxpool.Pool) *RekapRepo {
	return &RekapRepo{db: db}
}

func buildDateRangeConditions(filter domain.DateRangeFilter, alias string) ([]string, []any, error) {
	conditions := make([]string, 0, 4)
	args := make([]any, 0, 4)
	argIdx := 1

	col := "tanggal_transaksi"
	petugasCol := "petugas_id"
	if alias != "" {
		col = alias + ".tanggal_transaksi"
		petugasCol = alias + ".petugas_id"
	}

	if filter.Tanggal != "" {
		dayStart, err := time.ParseInLocation("2006-01-02", filter.Tanggal, domain.WIBLocation)
		if err != nil {
			return nil, nil, &domain.ValidationError{Field: "tanggal", Message: "format tanggal harus YYYY-MM-DD"}
		}
		dayEnd := dayStart.AddDate(0, 0, 1)
		conditions = append(conditions, fmt.Sprintf("%s >= $%d AND %s < $%d", col, argIdx, col, argIdx+1))
		args = append(args, dayStart, dayEnd)
		argIdx += 2
	} else {
		if filter.StartDate != "" {
			start, err := time.ParseInLocation("2006-01-02", filter.StartDate, domain.WIBLocation)
			if err != nil {
				return nil, nil, &domain.ValidationError{Field: "start_date", Message: "format start_date harus YYYY-MM-DD"}
			}
			conditions = append(conditions, fmt.Sprintf("%s >= $%d", col, argIdx))
			args = append(args, start)
			argIdx++
		}
		if filter.EndDate != "" {
			end, err := time.ParseInLocation("2006-01-02", filter.EndDate, domain.WIBLocation)
			if err != nil {
				return nil, nil, &domain.ValidationError{Field: "end_date", Message: "format end_date harus YYYY-MM-DD"}
			}
			endExclusive := end.AddDate(0, 0, 1)
			conditions = append(conditions, fmt.Sprintf("%s < $%d", col, argIdx))
			args = append(args, endExclusive)
			argIdx++
		}
	}

	if filter.PetugasID != nil {
		conditions = append(conditions, fmt.Sprintf("%s = $%d", petugasCol, argIdx))
		args = append(args, *filter.PetugasID)
	}

	return conditions, args, nil
}

func (r *RekapRepo) Summary(ctx context.Context, filter domain.DateRangeFilter) (*domain.RekapSummary, error) {
	conditions, args, err := buildDateRangeConditions(filter, "t")
	if err != nil {
		return nil, err
	}

	whereClause := ""
	if len(conditions) > 0 {
		whereClause = "WHERE " + strings.Join(conditions, " AND ")
	}

	var s domain.RekapSummary
	query := fmt.Sprintf(`
		SELECT
			COUNT(*)::bigint,
			COALESCE(SUM(t.jumlah_jiwa_fitrah), 0)::bigint,
			COALESCE(SUM(t.jumlah_hari_fidyah), 0)::bigint,
			COALESCE(SUM(t.total_nominal_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_tunai), 0)::text,
			COALESCE(SUM(t.nominal_transfer), 0)::text,
			COALESCE(SUM(t.nominal_fitrah_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_maal), 0)::text,
			COALESCE(SUM(t.nominal_infaq), 0)::text,
			COALESCE(SUM(t.nominal_wakaf), 0)::text,
			COALESCE(SUM(t.nominal_fidyah), 0)::text
		FROM transaksi t
		%s
	`, whereClause)

	if err := r.db.QueryRow(ctx, query, args...).Scan(
		&s.TotalTransaksi,
		&s.TotalJiwaFitrah,
		&s.TotalHariFidyah,
		&s.TotalNominalUang,
		&s.TotalBeratBerasKg,
		&s.TotalTunai,
		&s.TotalTransfer,
		&s.TotalFitrahUang,
		&s.TotalFitrahBerasKg,
		&s.TotalMaal,
		&s.TotalInfaq,
		&s.TotalWakaf,
		&s.TotalFidyah,
	); err != nil {
		return nil, fmt.Errorf("query rekap summary: %w", err)
	}

	return &s, nil
}

func (r *RekapRepo) Harian(ctx context.Context, filter domain.DateRangeFilter) ([]domain.RekapHarianItem, error) {
	conditions, args, err := buildDateRangeConditions(filter, "t")
	if err != nil {
		return nil, err
	}

	whereClause := ""
	if len(conditions) > 0 {
		whereClause = "WHERE " + strings.Join(conditions, " AND ")
	}

	query := fmt.Sprintf(`
		SELECT
			TO_CHAR((t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date, 'YYYY-MM-DD') AS tanggal,
			COUNT(*)::bigint,
			COALESCE(SUM(t.jumlah_jiwa_fitrah), 0)::bigint,
			COALESCE(SUM(t.total_nominal_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_tunai), 0)::text,
			COALESCE(SUM(t.nominal_transfer), 0)::text,
			COALESCE(SUM(t.nominal_fitrah_uang), 0)::text,
			COALESCE(SUM(t.nominal_maal), 0)::text,
			COALESCE(SUM(t.nominal_infaq), 0)::text,
			COALESCE(SUM(t.nominal_wakaf), 0)::text,
			COALESCE(SUM(t.nominal_fidyah), 0)::text
		FROM transaksi t
		%s
		GROUP BY (t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date
		ORDER BY (t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date ASC
	`, whereClause)

	rows, err := r.db.Query(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("query rekap harian: %w", err)
	}
	defer rows.Close()

	items := make([]domain.RekapHarianItem, 0)
	for rows.Next() {
		var item domain.RekapHarianItem
		if err := rows.Scan(
			&item.Tanggal,
			&item.JumlahTransaksi,
			&item.TotalJiwaFitrah,
			&item.TotalNominalUang,
			&item.TotalBeratBerasKg,
			&item.TotalTunai,
			&item.TotalTransfer,
			&item.TotalFitrahUang,
			&item.TotalMaal,
			&item.TotalInfaq,
			&item.TotalWakaf,
			&item.TotalFidyah,
		); err != nil {
			return nil, fmt.Errorf("scan rekap harian: %w", err)
		}
		items = append(items, item)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterate rekap harian: %w", err)
	}
	return items, nil
}

func (r *RekapRepo) PerRT(ctx context.Context, filter domain.DateRangeFilter) ([]domain.RekapPerRTItem, error) {
	conditions, args, err := buildDateRangeConditions(filter, "t")
	if err != nil {
		return nil, err
	}

	joinExtra := ""
	if len(conditions) > 0 {
		joinExtra = "AND " + strings.Join(conditions, " AND ")
	}

	query := fmt.Sprintf(`
		SELECT
			w.tempat_tinggal,
			COUNT(t.id)::bigint,
			COALESCE(SUM(t.jumlah_jiwa_fitrah), 0)::bigint,
			COALESCE(SUM(t.total_nominal_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_tunai), 0)::text,
			COALESCE(SUM(t.nominal_transfer), 0)::text,
			COALESCE(SUM(t.nominal_fitrah_uang), 0)::text,
			COALESCE(SUM(t.nominal_maal), 0)::text,
			COALESCE(SUM(t.nominal_infaq), 0)::text,
			COALESCE(SUM(t.nominal_wakaf), 0)::text,
			COALESCE(SUM(t.nominal_fidyah), 0)::text
		FROM wilayah_counter w
		LEFT JOIN transaksi t ON t.tempat_tinggal = w.tempat_tinggal %s
		GROUP BY w.tempat_tinggal
		ORDER BY
			CASE WHEN w.tempat_tinggal = 'UMUM' THEN 1 ELSE 0 END,
			w.tempat_tinggal ASC
	`, joinExtra)

	rows, err := r.db.Query(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("query rekap per rt: %w", err)
	}
	defer rows.Close()

	items := make([]domain.RekapPerRTItem, 0, 13)
	for rows.Next() {
		var item domain.RekapPerRTItem
		if err := rows.Scan(
			&item.TempatTinggal,
			&item.JumlahTransaksi,
			&item.TotalJiwaFitrah,
			&item.TotalNominalUang,
			&item.TotalBeratBerasKg,
			&item.TotalTunai,
			&item.TotalTransfer,
			&item.TotalFitrahUang,
			&item.TotalMaal,
			&item.TotalInfaq,
			&item.TotalWakaf,
			&item.TotalFidyah,
		); err != nil {
			return nil, fmt.Errorf("scan rekap per rt: %w", err)
		}
		items = append(items, item)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterate rekap per rt: %w", err)
	}
	return items, nil
}

func (r *RekapRepo) Petugas(ctx context.Context, filter domain.DateRangeFilter) (*domain.RekapPetugasResponse, error) {
	conditions, args, err := buildDateRangeConditions(filter, "t")
	if err != nil {
		return nil, err
	}

	whereClause := ""
	if len(conditions) > 0 {
		whereClause = "WHERE " + strings.Join(conditions, " AND ")
	}

	leaderboardQuery := fmt.Sprintf(`
		SELECT
			u.id,
			u.nama,
			u.email,
			COUNT(t.id)::bigint,
			COALESCE(SUM(t.total_nominal_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_tunai), 0)::text,
			COALESCE(SUM(t.nominal_transfer), 0)::text
		FROM transaksi t
		JOIN users u ON u.id = t.petugas_id
		%s
		GROUP BY u.id, u.nama, u.email
		ORDER BY COALESCE(SUM(t.total_nominal_uang), 0) DESC, COUNT(t.id) DESC, u.nama ASC
	`, whereClause)

	lbRows, err := r.db.Query(ctx, leaderboardQuery, args...)
	if err != nil {
		return nil, fmt.Errorf("query rekap petugas leaderboard: %w", err)
	}
	defer lbRows.Close()

	leaderboard := make([]domain.RekapPetugasLeaderboardItem, 0)
	for lbRows.Next() {
		var item domain.RekapPetugasLeaderboardItem
		if err := lbRows.Scan(
			&item.PetugasID,
			&item.NamaPetugas,
			&item.Email,
			&item.JumlahTransaksi,
			&item.TotalNominalUang,
			&item.TotalBeratBerasKg,
			&item.TotalTunai,
			&item.TotalTransfer,
		); err != nil {
			return nil, fmt.Errorf("scan rekap petugas leaderboard: %w", err)
		}
		leaderboard = append(leaderboard, item)
	}
	if err := lbRows.Err(); err != nil {
		return nil, fmt.Errorf("iterate rekap petugas leaderboard: %w", err)
	}

	harianQuery := fmt.Sprintf(`
		SELECT
			TO_CHAR((t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date, 'YYYY-MM-DD') AS tanggal,
			u.id,
			u.nama,
			COUNT(t.id)::bigint,
			COALESCE(SUM(t.total_nominal_uang), 0)::text,
			COALESCE(SUM(t.berat_fitrah_beras_kg), 0)::text,
			COALESCE(SUM(t.nominal_tunai), 0)::text,
			COALESCE(SUM(t.nominal_transfer), 0)::text
		FROM transaksi t
		JOIN users u ON u.id = t.petugas_id
		%s
		GROUP BY (t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date, u.id, u.nama
		ORDER BY (t.tanggal_transaksi AT TIME ZONE 'Asia/Jakarta')::date DESC, COALESCE(SUM(t.total_nominal_uang), 0) DESC, u.nama ASC
	`, whereClause)

	hRows, err := r.db.Query(ctx, harianQuery, args...)
	if err != nil {
		return nil, fmt.Errorf("query rekap petugas harian: %w", err)
	}
	defer hRows.Close()

	harian := make([]domain.RekapPetugasHarianItem, 0)
	for hRows.Next() {
		var item domain.RekapPetugasHarianItem
		if err := hRows.Scan(
			&item.Tanggal,
			&item.PetugasID,
			&item.NamaPetugas,
			&item.JumlahTransaksi,
			&item.TotalNominalUang,
			&item.TotalBeratBerasKg,
			&item.TotalTunai,
			&item.TotalTransfer,
		); err != nil {
			return nil, fmt.Errorf("scan rekap petugas harian: %w", err)
		}
		harian = append(harian, item)
	}
	if err := hRows.Err(); err != nil {
		return nil, fmt.Errorf("iterate rekap petugas harian: %w", err)
	}

	return &domain.RekapPetugasResponse{
		Leaderboard: leaderboard,
		Harian:      harian,
	}, nil
}
