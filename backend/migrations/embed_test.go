package migrations

import (
	"strings"
	"testing"
)

func TestEmbeddedMigrations(t *testing.T) {
	data, err := Files.ReadFile("001_init.sql")
	if err != nil {
		t.Fatalf("gagal membaca 001_init.sql dari embed.FS: %v", err)
	}
	sqlText := string(data)
	for _, table := range []string{"users", "tarif_acuan", "wilayah_counter", "transaksi", "audit_logs"} {
		if !strings.Contains(sqlText, table) {
			t.Fatalf("tabel %q tidak ditemukan pada 001_init.sql", table)
		}
	}
}
