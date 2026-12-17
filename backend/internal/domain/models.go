package domain

import (
	"time"

	"github.com/google/uuid"
	"github.com/shopspring/decimal"
)

type User struct {
	ID           uuid.UUID `json:"id"`
	Email        string    `json:"email"`
	Nama         string    `json:"nama"`
	PasswordHash string    `json:"-"`
	Role         string    `json:"role"` // ADMIN | PETUGAS
	IsActive     bool      `json:"is_active"`
	CreatedAt    time.Time `json:"created_at"`
}

type TarifAcuan struct {
	ID                 int             `json:"id"`
	FitrahUangPerJiwa  decimal.Decimal `json:"fitrah_uang_per_jiwa"`
	FitrahBerasPerJiwa decimal.Decimal `json:"fitrah_beras_per_jiwa_kg"`
	FidyahUangPerHari  decimal.Decimal `json:"fidyah_uang_per_hari"`
	UpdatedAt          time.Time       `json:"updated_at"`
}

type CreateTransaksiRequest struct {
	TempatTinggal         string          `json:"tempat_tinggal"`
	NamaMuzakkiPerwakilan string          `json:"nama_muzakki_perwakilan"`
	PilihanZISWAF         []string        `json:"pilihan_ziswaf"`
	JumlahJiwaFitrah      int             `json:"jumlah_jiwa_fitrah"`
	NamaMuzakkiFitrah     []string        `json:"nama_muzakki_fitrah"`
	NominalFitrahUang     decimal.Decimal `json:"nominal_fitrah_uang"`
	BeratFitrahBerasKg    decimal.Decimal `json:"berat_fitrah_beras_kg"`
	NominalMaal           decimal.Decimal `json:"nominal_maal"`
	NominalInfaq          decimal.Decimal `json:"nominal_infaq"`
	NominalWakaf          decimal.Decimal `json:"nominal_wakaf"`
	NamaMuzakkiFidyah     []string        `json:"nama_muzakki_fidyah"`
	JumlahHariFidyah      int             `json:"jumlah_hari_fidyah"`
	NominalFidyah         decimal.Decimal `json:"nominal_fidyah"`
	MetodePembayaran      string          `json:"metode_pembayaran"` // TUNAI | TRANSFER | KOMBINASI
	NominalTunai          decimal.Decimal `json:"nominal_tunai"`
	NominalTransfer       decimal.Decimal `json:"nominal_transfer"`
	BuktiBayarPath        *string         `json:"bukti_bayar_path"`
	Alasan                string          `json:"alasan,omitempty"`
}

type Transaksi struct {
	ID                    uuid.UUID       `json:"id"`
	NomorUrut             int             `json:"nomor_urut"`
	KodeTransaksi         string          `json:"kode_transaksi"`
	TanggalTransaksi      time.Time       `json:"tanggal_transaksi"`
	TempatTinggal         string          `json:"tempat_tinggal"`
	NamaMuzakkiPerwakilan string          `json:"nama_muzakki_perwakilan"`
	PilihanZISWAF         []string        `json:"pilihan_ziswaf"`
	JumlahJiwaFitrah      int             `json:"jumlah_jiwa_fitrah"`
	NamaMuzakkiFitrah     []string        `json:"nama_muzakki_fitrah"`
	NominalFitrahUang     decimal.Decimal `json:"nominal_fitrah_uang"`
	BeratFitrahBerasKg    decimal.Decimal `json:"berat_fitrah_beras_kg"`
	NominalMaal           decimal.Decimal `json:"nominal_maal"`
	NominalInfaq          decimal.Decimal `json:"nominal_infaq"`
	NominalWakaf          decimal.Decimal `json:"nominal_wakaf"`
	NamaMuzakkiFidyah     []string        `json:"nama_muzakki_fidyah"`
	JumlahHariFidyah      int             `json:"jumlah_hari_fidyah"`
	NominalFidyah         decimal.Decimal `json:"nominal_fidyah"`
	TotalNominalUang      decimal.Decimal `json:"total_nominal_uang"`
	MetodePembayaran      string          `json:"metode_pembayaran"`
	NominalTunai          decimal.Decimal `json:"nominal_tunai"`
	NominalTransfer       decimal.Decimal `json:"nominal_transfer"`
	BuktiBayarPath        *string         `json:"bukti_bayar_path"`
	PetugasID             uuid.UUID       `json:"petugas_id"`
	NamaPetugas           string          `json:"nama_petugas,omitempty"`
}
