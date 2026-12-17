-- 001_init.sql
-- Skema database Sistem Pencatatan ZISWAF Masjid Al Falah Sariasih (PostgreSQL 18)

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email TEXT NOT NULL UNIQUE,
    nama TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('ADMIN', 'PETUGAS')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tarif_acuan (
    id INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    fitrah_uang_per_jiwa NUMERIC(15,2) NOT NULL DEFAULT 40000.00 CHECK (fitrah_uang_per_jiwa >= 0),
    fitrah_beras_per_jiwa_kg NUMERIC(8,2) NOT NULL DEFAULT 2.50 CHECK (fitrah_beras_per_jiwa_kg >= 0),
    fidyah_uang_per_hari NUMERIC(15,2) NOT NULL DEFAULT 45000.00 CHECK (fidyah_uang_per_hari >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO tarif_acuan (id, fitrah_uang_per_jiwa, fitrah_beras_per_jiwa_kg, fidyah_uang_per_hari)
VALUES (1, 40000.00, 2.50, 45000.00)
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS wilayah_counter (
    tempat_tinggal TEXT PRIMARY KEY,
    last_nomor INT NOT NULL DEFAULT 0 CHECK (last_nomor >= 0)
);

INSERT INTO wilayah_counter (tempat_tinggal, last_nomor) VALUES
    ('RT 01', 0),
    ('RT 02', 0),
    ('RT 03', 0),
    ('RT 04', 0),
    ('RT 05', 0),
    ('RT 06', 0),
    ('RT 07', 0),
    ('RT 08', 0),
    ('RT 09', 0),
    ('RT 10', 0),
    ('RT 11', 0),
    ('RT 12', 0),
    ('UMUM', 0)
ON CONFLICT (tempat_tinggal) DO NOTHING;

CREATE TABLE IF NOT EXISTS transaksi (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nomor_urut INT NOT NULL CHECK (nomor_urut > 0),
    kode_transaksi TEXT NOT NULL UNIQUE,
    tanggal_transaksi TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    tempat_tinggal TEXT NOT NULL REFERENCES wilayah_counter(tempat_tinggal),
    nama_muzakki_perwakilan TEXT NOT NULL,
    pilihan_ziswaf JSONB NOT NULL DEFAULT '[]'::jsonb,
    jumlah_jiwa_fitrah INT NOT NULL DEFAULT 0 CHECK (jumlah_jiwa_fitrah >= 0),
    nama_muzakki_fitrah JSONB NOT NULL DEFAULT '[]'::jsonb,
    nominal_fitrah_uang NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_fitrah_uang >= 0),
    berat_fitrah_beras_kg NUMERIC(8,2) NOT NULL DEFAULT 0.00 CHECK (berat_fitrah_beras_kg >= 0),
    nominal_maal NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_maal >= 0),
    nominal_infaq NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_infaq >= 0),
    nominal_wakaf NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_wakaf >= 0),
    nama_muzakki_fidyah JSONB NOT NULL DEFAULT '[]'::jsonb,
    jumlah_hari_fidyah INT NOT NULL DEFAULT 0 CHECK (jumlah_hari_fidyah >= 0),
    nominal_fidyah NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_fidyah >= 0),
    total_nominal_uang NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (total_nominal_uang >= 0),
    metode_pembayaran TEXT NOT NULL CHECK (metode_pembayaran IN ('TUNAI', 'TRANSFER', 'KOMBINASI')),
    nominal_tunai NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_tunai >= 0),
    nominal_transfer NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (nominal_transfer >= 0),
    bukti_bayar_path TEXT,
    petugas_id UUID NOT NULL REFERENCES users(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_transaksi_wilayah_nomor UNIQUE (tempat_tinggal, nomor_urut),
    CONSTRAINT chk_transaksi_pembayaran_sum CHECK (nominal_tunai + nominal_transfer = total_nominal_uang)
);

CREATE INDEX IF NOT EXISTS idx_transaksi_tanggal ON transaksi (tanggal_transaksi DESC);
CREATE INDEX IF NOT EXISTS idx_transaksi_petugas_tanggal ON transaksi (petugas_id, tanggal_transaksi DESC);
CREATE INDEX IF NOT EXISTS idx_transaksi_tempat_tanggal ON transaksi (tempat_tinggal, tanggal_transaksi DESC);
CREATE INDEX IF NOT EXISTS idx_transaksi_metode_tanggal ON transaksi (metode_pembayaran, tanggal_transaksi DESC);

CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    table_name TEXT NOT NULL,
    record_id UUID NOT NULL,
    action TEXT NOT NULL CHECK (action IN ('UPDATE', 'DELETE')),
    actor_id UUID NOT NULL REFERENCES users(id),
    alasan TEXT NOT NULL DEFAULT '',
    data_before JSONB,
    data_after JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE audit_logs ADD COLUMN IF NOT EXISTS alasan TEXT NOT NULL DEFAULT '';

CREATE INDEX IF NOT EXISTS idx_audit_logs_record ON audit_logs (table_name, record_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_actor ON audit_logs (actor_id, created_at DESC);
