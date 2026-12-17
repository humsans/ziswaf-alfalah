package domain

import (
	"errors"
	"fmt"
	"strings"

	"github.com/shopspring/decimal"
)

const (
	RoleAdmin   = "ADMIN"
	RolePetugas = "PETUGAS"

	MetodeTunai     = "TUNAI"
	MetodeTransfer  = "TRANSFER"
	MetodeKombinasi = "KOMBINASI"
)

var (
	ErrNotFound     = errors.New("data tidak ditemukan")
	ErrConflict     = errors.New("data sudah ada")
	ErrUnauthorized = errors.New("tidak terautentikasi")
	ErrForbidden    = errors.New("akses ditolak")
	ErrInvalidInput = errors.New("input tidak valid")
)

// ValidationError merepresentasikan kesalahan validasi domain dengan pesan yang ramah pengguna.
type ValidationError struct {
	Field   string
	Message string
}

func (e *ValidationError) Error() string {
	if e.Field == "" {
		return e.Message
	}
	return fmt.Sprintf("%s: %s", e.Field, e.Message)
}

func (e *ValidationError) Unwrap() error {
	return ErrInvalidInput
}

var validTempatTinggal = map[string]struct{}{
	"RT 01": {}, "RT 02": {}, "RT 03": {}, "RT 04": {},
	"RT 05": {}, "RT 06": {}, "RT 07": {}, "RT 08": {},
	"RT 09": {}, "RT 10": {}, "RT 11": {}, "RT 12": {},
	"UMUM": {},
}

func IsValidTempatTinggal(tempat string) bool {
	_, ok := validTempatTinggal[tempat]
	return ok
}

func IsValidMetodePembayaran(metode string) bool {
	switch metode {
	case MetodeTunai, MetodeTransfer, MetodeKombinasi:
		return true
	default:
		return false
	}
}

func IsValidRole(role string) bool {
	return role == RoleAdmin || role == RolePetugas
}

// CalculateTotalNominalUang menjumlahkan seluruh komponen nominal uang ZISWAF secara presisi menggunakan decimal.
func CalculateTotalNominalUang(req CreateTransaksiRequest) decimal.Decimal {
	return req.NominalFitrahUang.
		Add(req.NominalMaal).
		Add(req.NominalInfaq).
		Add(req.NominalWakaf).
		Add(req.NominalFidyah)
}

// ValidateAndCalculate memvalidasi aturan bisnis ZISWAF dan menghitung total_nominal_uang.
func ValidateAndCalculate(req *CreateTransaksiRequest) (decimal.Decimal, error) {
	req.TempatTinggal = strings.TrimSpace(req.TempatTinggal)
	req.NamaMuzakkiPerwakilan = strings.TrimSpace(req.NamaMuzakkiPerwakilan)
	req.MetodePembayaran = strings.ToUpper(strings.TrimSpace(req.MetodePembayaran))

	if req.PilihanZISWAF == nil {
		req.PilihanZISWAF = []string{}
	}
	if req.NamaMuzakkiFitrah == nil {
		req.NamaMuzakkiFitrah = []string{}
	}
	if req.NamaMuzakkiFidyah == nil {
		req.NamaMuzakkiFidyah = []string{}
	}

	if !IsValidTempatTinggal(req.TempatTinggal) {
		return decimal.Zero, &ValidationError{
			Field:   "tempat_tinggal",
			Message: "wilayah harus berupa RT 01 sampai RT 12 atau UMUM",
		}
	}
	if req.NamaMuzakkiPerwakilan == "" {
		return decimal.Zero, &ValidationError{
			Field:   "nama_muzakki_perwakilan",
			Message: "nama muzakki perwakilan wajib diisi",
		}
	}

	if req.JumlahJiwaFitrah < 0 {
		return decimal.Zero, &ValidationError{Field: "jumlah_jiwa_fitrah", Message: "tidak boleh negatif"}
	}
	if req.JumlahHariFidyah < 0 {
		return decimal.Zero, &ValidationError{Field: "jumlah_hari_fidyah", Message: "tidak boleh negatif"}
	}

	decimalFields := []struct {
		name string
		val  decimal.Decimal
	}{
		{"nominal_fitrah_uang", req.NominalFitrahUang},
		{"berat_fitrah_beras_kg", req.BeratFitrahBerasKg},
		{"nominal_maal", req.NominalMaal},
		{"nominal_infaq", req.NominalInfaq},
		{"nominal_wakaf", req.NominalWakaf},
		{"nominal_fidyah", req.NominalFidyah},
		{"nominal_tunai", req.NominalTunai},
		{"nominal_transfer", req.NominalTransfer},
	}
	for _, f := range decimalFields {
		if f.val.IsNegative() {
			return decimal.Zero, &ValidationError{Field: f.name, Message: "tidak boleh negatif"}
		}
	}

	totalUang := CalculateTotalNominalUang(*req)
	if totalUang.IsZero() && req.BeratFitrahBerasKg.IsZero() {
		return decimal.Zero, &ValidationError{
			Message: "minimal harus ada nominal uang atau berat beras zakat",
		}
	}

	// Jika transaksi murni zakat fitrah beras (total uang = 0), default metode pembayaran ke TUNAI jika kosong.
	if totalUang.IsZero() && req.MetodePembayaran == "" {
		req.MetodePembayaran = MetodeTunai
	}

	if !IsValidMetodePembayaran(req.MetodePembayaran) {
		return decimal.Zero, &ValidationError{
			Field:   "metode_pembayaran",
			Message: "metode pembayaran harus TUNAI, TRANSFER, atau KOMBINASI",
		}
	}

	if !req.NominalTunai.Add(req.NominalTransfer).Equal(totalUang) {
		return decimal.Zero, &ValidationError{
			Field:   "metode_pembayaran",
			Message: "jumlah tunai + transfer harus sama dengan total nominal uang",
		}
	}

	if totalUang.IsPositive() {
		switch req.MetodePembayaran {
		case MetodeTunai:
			if !req.NominalTransfer.IsZero() || !req.NominalTunai.Equal(totalUang) {
				return decimal.Zero, &ValidationError{
					Field:   "nominal_tunai",
					Message: "metode TUNAI mengharuskan nominal transfer 0 dan nominal tunai sama dengan total uang",
				}
			}
		case MetodeTransfer:
			if !req.NominalTunai.IsZero() || !req.NominalTransfer.Equal(totalUang) {
				return decimal.Zero, &ValidationError{
					Field:   "nominal_transfer",
					Message: "metode TRANSFER mengharuskan nominal tunai 0 dan nominal transfer sama dengan total uang",
				}
			}
		case MetodeKombinasi:
			if !req.NominalTunai.IsPositive() || !req.NominalTransfer.IsPositive() {
				return decimal.Zero, &ValidationError{
					Field:   "metode_pembayaran",
					Message: "metode KOMBINASI mengharuskan nominal tunai dan transfer masing-masing lebih dari 0",
				}
			}
		}
	}

	return totalUang, nil
}
