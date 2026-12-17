package domain

import (
	"errors"
	"testing"

	"github.com/shopspring/decimal"
)

func dec(v string) decimal.Decimal {
	d, err := decimal.NewFromString(v)
	if err != nil {
		panic(err)
	}
	return d
}

func TestCalculateTotalNominalUang(t *testing.T) {
	tests := []struct {
		name string
		req  CreateTransaksiRequest
		want string
	}{
		{
			name: "gabungan 5 kategori ZISWAF lengkap",
			req: CreateTransaksiRequest{
				NominalFitrahUang:  dec("160000.00"),
				BeratFitrahBerasKg: dec("2.50"), // beras tidak ikut dijumlahkan ke nominal uang
				NominalMaal:        dec("2500000.00"),
				NominalInfaq:       dec("50000.50"),
				NominalWakaf:       dec("1000000.25"),
				NominalFidyah:      dec("135000.25"),
			},
			want: "3845001.00",
		},
		{
			name: "presisi desimal tanpa galat floating point",
			req: CreateTransaksiRequest{
				NominalFitrahUang: dec("0.10"),
				NominalMaal:       dec("0.20"),
				NominalInfaq:      dec("100000000.05"),
				NominalWakaf:      dec("250000000.65"),
				NominalFidyah:     dec("50000.00"),
			},
			want: "350050001.00",
		},
		{
			name: "hanya zakat fitrah beras tanpa uang",
			req: CreateTransaksiRequest{
				BeratFitrahBerasKg: dec("7.50"),
			},
			want: "0",
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := CalculateTotalNominalUang(tc.req)
			want := dec(tc.want)
			if !got.Equal(want) {
				t.Fatalf("CalculateTotalNominalUang() = %s, ingin %s", got.String(), want.String())
			}
		})
	}
}

func TestValidateAndCalculate(t *testing.T) {
	tests := []struct {
		name       string
		req        CreateTransaksiRequest
		wantTotal  string
		wantMetode string
		wantErr    bool
	}{
		{
			name: "TUNAI valid dengan 5 kategori",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 01",
				NamaMuzakkiPerwakilan: "Ahmad Fauzi",
				PilihanZISWAF:         []string{"ZAKAT_FITRAH", "ZAKAT_MAAL", "INFAQ", "WAKAF", "FIDYAH"},
				JumlahJiwaFitrah:      4,
				NamaMuzakkiFitrah:     []string{"Ahmad", "Siti", "Budi", "Ani"},
				NominalFitrahUang:     dec("160000"),
				NominalMaal:           dec("1000000"),
				NominalInfaq:          dec("50000"),
				NominalWakaf:          dec("200000"),
				NamaMuzakkiFidyah:     []string{"Kakek Ahmad"},
				JumlahHariFidyah:      3,
				NominalFidyah:         dec("135000"),
				MetodePembayaran:      MetodeTunai,
				NominalTunai:          dec("1545000"),
				NominalTransfer:       decimal.Zero,
			},
			wantTotal:  "1545000",
			wantMetode: MetodeTunai,
			wantErr:    false,
		},
		{
			name: "TRANSFER valid untuk warga UMUM",
			req: CreateTransaksiRequest{
				TempatTinggal:         "UMUM",
				NamaMuzakkiPerwakilan: "H. Ridwan",
				NominalMaal:           dec("5000000.00"),
				NominalInfaq:          dec("250000.00"),
				MetodePembayaran:      MetodeTransfer,
				NominalTunai:          decimal.Zero,
				NominalTransfer:       dec("5250000.00"),
			},
			wantTotal:  "5250000.00",
			wantMetode: MetodeTransfer,
			wantErr:    false,
		},
		{
			name: "KOMBINASI tunai + transfer tepat sama dengan total",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 12",
				NamaMuzakkiPerwakilan: "Dewi Lestari",
				NominalFitrahUang:     dec("120000.50"),
				NominalInfaq:          dec("79999.50"),
				NominalWakaf:          dec("300000.00"),
				MetodePembayaran:      MetodeKombinasi,
				NominalTunai:          dec("150000.25"),
				NominalTransfer:       dec("349999.75"),
			},
			wantTotal:  "500000.00",
			wantMetode: MetodeKombinasi,
			wantErr:    false,
		},
		{
			name: "murni zakat fitrah beras dengan metode kosong otomatis TUNAI",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 05",
				NamaMuzakkiPerwakilan: "Suryadi",
				JumlahJiwaFitrah:      3,
				BeratFitrahBerasKg:    dec("7.50"),
				MetodePembayaran:      "",
				NominalTunai:          decimal.Zero,
				NominalTransfer:       decimal.Zero,
			},
			wantTotal:  "0",
			wantMetode: MetodeTunai,
			wantErr:    false,
		},
		{
			name: "gagal jika jumlah tunai + transfer lebih kecil dari total",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 02",
				NamaMuzakkiPerwakilan: "Budi",
				NominalFitrahUang:     dec("80000"),
				NominalInfaq:          dec("20000"),
				MetodePembayaran:      MetodeKombinasi,
				NominalTunai:          dec("50000"),
				NominalTransfer:       dec("40000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika jumlah tunai + transfer lebih besar dari total",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 02",
				NamaMuzakkiPerwakilan: "Budi",
				NominalFitrahUang:     dec("80000"),
				MetodePembayaran:      MetodeKombinasi,
				NominalTunai:          dec("50000"),
				NominalTransfer:       dec("40000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika metode TUNAI tetapi ada nominal transfer",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 03",
				NamaMuzakkiPerwakilan: "Candra",
				NominalInfaq:          dec("100000"),
				MetodePembayaran:      MetodeTunai,
				NominalTunai:          dec("50000"),
				NominalTransfer:       dec("50000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika metode TRANSFER tetapi ada nominal tunai",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 03",
				NamaMuzakkiPerwakilan: "Candra",
				NominalInfaq:          dec("100000"),
				MetodePembayaran:      MetodeTransfer,
				NominalTunai:          dec("25000"),
				NominalTransfer:       dec("75000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika metode KOMBINASI tetapi salah satu bernilai 0",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 04",
				NamaMuzakkiPerwakilan: "Dina",
				NominalInfaq:          dec("100000"),
				MetodePembayaran:      MetodeKombinasi,
				NominalTunai:          dec("100000"),
				NominalTransfer:       decimal.Zero,
			},
			wantErr: true,
		},
		{
			name: "gagal jika uang dan beras sama-sama 0",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 01",
				NamaMuzakkiPerwakilan: "Eko",
				MetodePembayaran:      MetodeTunai,
			},
			wantErr: true,
		},
		{
			name: "gagal jika wilayah tidak valid",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 13",
				NamaMuzakkiPerwakilan: "Fajar",
				NominalInfaq:          dec("50000"),
				MetodePembayaran:      MetodeTunai,
				NominalTunai:          dec("50000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika nominal negatif",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 01",
				NamaMuzakkiPerwakilan: "Gita",
				NominalFitrahUang:     dec("80000"),
				NominalInfaq:          dec("-10000"),
				MetodePembayaran:      MetodeTunai,
				NominalTunai:          dec("70000"),
			},
			wantErr: true,
		},
		{
			name: "gagal jika nama muzakki perwakilan kosong",
			req: CreateTransaksiRequest{
				TempatTinggal:         "RT 01",
				NamaMuzakkiPerwakilan: "   ",
				NominalInfaq:          dec("50000"),
				MetodePembayaran:      MetodeTunai,
				NominalTunai:          dec("50000"),
			},
			wantErr: true,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			req := tc.req
			gotTotal, err := ValidateAndCalculate(&req)
			if tc.wantErr {
				if err == nil {
					t.Fatalf("diharapkan error, tetapi mendapatkan nil (total=%s)", gotTotal.String())
				}
				if !errors.Is(err, ErrInvalidInput) {
					t.Fatalf("error %v tidak membungkus ErrInvalidInput", err)
				}
				return
			}
			if err != nil {
				t.Fatalf("tidak diharapkan error, tetapi mendapatkan: %v", err)
			}
			if !gotTotal.Equal(dec(tc.wantTotal)) {
				t.Fatalf("total = %s, ingin %s", gotTotal.String(), tc.wantTotal)
			}
			if tc.wantMetode != "" && req.MetodePembayaran != tc.wantMetode {
				t.Fatalf("metode_pembayaran = %s, ingin %s", req.MetodePembayaran, tc.wantMetode)
			}
			if req.PilihanZISWAF == nil || req.NamaMuzakkiFitrah == nil || req.NamaMuzakkiFidyah == nil {
				t.Fatalf("slice JSONB harus dinormalisasi menjadi non-nil")
			}
		})
	}
}
