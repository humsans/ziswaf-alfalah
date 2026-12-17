package domain

import (
	"time"

	"github.com/google/uuid"
	"github.com/shopspring/decimal"
)

type TransaksiFilter struct {
	Tanggal          string // YYYY-MM-DD (WIB)
	TempatTinggal    string
	MetodePembayaran string
	PetugasID        *uuid.UUID
	Search           string
	Page             int
	Limit            int
}

type TransaksiListResponse struct {
	Data       []Transaksi `json:"data"`
	Total      int64       `json:"total"`
	Page       int         `json:"page"`
	Limit      int         `json:"limit"`
	TotalPages int         `json:"total_pages"`
}

type DateRangeFilter struct {
	Tanggal   string // YYYY-MM-DD (WIB)
	StartDate string // YYYY-MM-DD (WIB)
	EndDate   string // YYYY-MM-DD (WIB)
	PetugasID *uuid.UUID
}

type RekapSummary struct {
	TotalTransaksi     int64           `json:"total_transaksi"`
	TotalJiwaFitrah    int64           `json:"total_jiwa_fitrah"`
	TotalHariFidyah    int64           `json:"total_hari_fidyah"`
	TotalNominalUang   decimal.Decimal `json:"total_nominal_uang"`
	TotalBeratBerasKg  decimal.Decimal `json:"total_berat_beras_kg"`
	TotalTunai         decimal.Decimal `json:"total_tunai"`
	TotalTransfer      decimal.Decimal `json:"total_transfer"`
	TotalFitrahUang    decimal.Decimal `json:"total_fitrah_uang"`
	TotalFitrahBerasKg decimal.Decimal `json:"total_fitrah_beras_kg"`
	TotalMaal          decimal.Decimal `json:"total_maal"`
	TotalInfaq         decimal.Decimal `json:"total_infaq"`
	TotalWakaf         decimal.Decimal `json:"total_wakaf"`
	TotalFidyah        decimal.Decimal `json:"total_fidyah"`
}

type RekapHarianItem struct {
	Tanggal           string          `json:"tanggal"`
	JumlahTransaksi   int64           `json:"jumlah_transaksi"`
	TotalJiwaFitrah   int64           `json:"total_jiwa_fitrah"`
	TotalNominalUang  decimal.Decimal `json:"total_nominal_uang"`
	TotalBeratBerasKg decimal.Decimal `json:"total_berat_beras_kg"`
	TotalTunai        decimal.Decimal `json:"total_tunai"`
	TotalTransfer     decimal.Decimal `json:"total_transfer"`
	TotalFitrahUang   decimal.Decimal `json:"total_fitrah_uang"`
	TotalMaal         decimal.Decimal `json:"total_maal"`
	TotalInfaq        decimal.Decimal `json:"total_infaq"`
	TotalWakaf        decimal.Decimal `json:"total_wakaf"`
	TotalFidyah       decimal.Decimal `json:"total_fidyah"`
}

type RekapPerRTItem struct {
	TempatTinggal     string          `json:"tempat_tinggal"`
	JumlahTransaksi   int64           `json:"jumlah_transaksi"`
	TotalJiwaFitrah   int64           `json:"total_jiwa_fitrah"`
	TotalNominalUang  decimal.Decimal `json:"total_nominal_uang"`
	TotalBeratBerasKg decimal.Decimal `json:"total_berat_beras_kg"`
	TotalTunai        decimal.Decimal `json:"total_tunai"`
	TotalTransfer     decimal.Decimal `json:"total_transfer"`
	TotalFitrahUang   decimal.Decimal `json:"total_fitrah_uang"`
	TotalMaal         decimal.Decimal `json:"total_maal"`
	TotalInfaq        decimal.Decimal `json:"total_infaq"`
	TotalWakaf        decimal.Decimal `json:"total_wakaf"`
	TotalFidyah       decimal.Decimal `json:"total_fidyah"`
}

type RekapPetugasLeaderboardItem struct {
	PetugasID         uuid.UUID       `json:"petugas_id"`
	NamaPetugas       string          `json:"nama_petugas"`
	Email             string          `json:"email"`
	JumlahTransaksi   int64           `json:"jumlah_transaksi"`
	TotalNominalUang  decimal.Decimal `json:"total_nominal_uang"`
	TotalBeratBerasKg decimal.Decimal `json:"total_berat_beras_kg"`
	TotalTunai        decimal.Decimal `json:"total_tunai"`
	TotalTransfer     decimal.Decimal `json:"total_transfer"`
}

type RekapPetugasHarianItem struct {
	Tanggal           string          `json:"tanggal"`
	PetugasID         uuid.UUID       `json:"petugas_id"`
	NamaPetugas       string          `json:"nama_petugas"`
	JumlahTransaksi   int64           `json:"jumlah_transaksi"`
	TotalNominalUang  decimal.Decimal `json:"total_nominal_uang"`
	TotalBeratBerasKg decimal.Decimal `json:"total_berat_beras_kg"`
	TotalTunai        decimal.Decimal `json:"total_tunai"`
	TotalTransfer     decimal.Decimal `json:"total_transfer"`
}

type RekapPetugasResponse struct {
	Leaderboard []RekapPetugasLeaderboardItem `json:"leaderboard"`
	Harian      []RekapPetugasHarianItem      `json:"harian"`
}

// WIBLocation mengembalikan zona waktu WIB (UTC+7) tanpa bergantung pada OS tzdata.
var WIBLocation = time.FixedZone("WIB", 7*3600)
