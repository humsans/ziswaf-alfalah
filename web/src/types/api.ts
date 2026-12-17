export type UserRole = 'ADMIN' | 'PETUGAS';

export type MetodePembayaran = 'TUNAI' | 'TRANSFER' | 'KOMBINASI';

export const WILAYAH_LIST = [
  'RT 01',
  'RT 02',
  'RT 03',
  'RT 04',
  'RT 05',
  'RT 06',
  'RT 07',
  'RT 08',
  'RT 09',
  'RT 10',
  'RT 11',
  'RT 12',
  'UMUM',
] as const;

export const ZISWAF_KATEGORI_LIST = [
  { id: 'ZAKAT_FITRAH', label: 'Zakat Fitrah' },
  { id: 'ZAKAT_MAAL', label: 'Zakat Maal' },
  { id: 'INFAQ', label: 'Infaq / Shadaqah' },
  { id: 'WAKAF', label: 'Wakaf' },
  { id: 'FIDYAH', label: 'Fidyah' },
] as const;

export interface User {
  id: string;
  email: string;
  nama: string;
  role: UserRole;
  is_active: boolean;
  created_at: string;
}

export interface LoginResponse {
  token: string;
  expires_at: string;
  user: User;
}

export interface TarifAcuan {
  id: number;
  fitrah_uang_per_jiwa: string;
  fitrah_beras_per_jiwa_kg: string;
  fidyah_uang_per_hari: string;
  updated_at: string;
}

export interface Transaksi {
  id: string;
  nomor_urut: number;
  kode_transaksi: string;
  tanggal_transaksi: string;
  tempat_tinggal: string;
  nama_muzakki_perwakilan: string;
  pilihan_ziswaf: string[];
  jumlah_jiwa_fitrah: number;
  nama_muzakki_fitrah: string[];
  nominal_fitrah_uang: string;
  berat_fitrah_beras_kg: string;
  nominal_maal: string;
  nominal_infaq: string;
  nominal_wakaf: string;
  nama_muzakki_fidyah: string[];
  jumlah_hari_fidyah: number;
  nominal_fidyah: string;
  total_nominal_uang: string;
  metode_pembayaran: MetodePembayaran;
  nominal_tunai: string;
  nominal_transfer: string;
  bukti_bayar_path: string | null;
  petugas_id: string;
  nama_petugas?: string;
}

export interface TransaksiListResponse {
  data: Transaksi[];
  total: number;
  page: number;
  limit: number;
  total_pages: number;
}

export interface UpdateTransaksiPayload {
  tempat_tinggal: string;
  nama_muzakki_perwakilan: string;
  pilihan_ziswaf: string[];
  jumlah_jiwa_fitrah: number;
  nama_muzakki_fitrah: string[];
  nominal_fitrah_uang: string;
  berat_fitrah_beras_kg: string;
  nominal_maal: string;
  nominal_infaq: string;
  nominal_wakaf: string;
  nama_muzakki_fidyah: string[];
  jumlah_hari_fidyah: number;
  nominal_fidyah: string;
  metode_pembayaran: MetodePembayaran;
  nominal_tunai: string;
  nominal_transfer: string;
  bukti_bayar_path: string | null;
  alasan: string;
}

export interface RekapSummary {
  total_transaksi: number;
  total_jiwa_fitrah: number;
  total_hari_fidyah: number;
  total_nominal_uang: string;
  total_berat_beras_kg: string;
  total_tunai: string;
  total_transfer: string;
  total_fitrah_uang: string;
  total_fitrah_beras_kg: string;
  total_maal: string;
  total_infaq: string;
  total_wakaf: string;
  total_fidyah: string;
}

export interface RekapHarianItem {
  tanggal: string;
  jumlah_transaksi: number;
  total_jiwa_fitrah: number;
  total_nominal_uang: string;
  total_berat_beras_kg: string;
  total_tunai: string;
  total_transfer: string;
  total_fitrah_uang: string;
  total_maal: string;
  total_infaq: string;
  total_wakaf: string;
  total_fidyah: string;
}

export interface RekapPerRTItem {
  tempat_tinggal: string;
  jumlah_transaksi: number;
  total_jiwa_fitrah: number;
  total_nominal_uang: string;
  total_berat_beras_kg: string;
  total_tunai: string;
  total_transfer: string;
  total_fitrah_uang: string;
  total_maal: string;
  total_infaq: string;
  total_wakaf: string;
  total_fidyah: string;
}

export interface RekapPetugasLeaderboardItem {
  petugas_id: string;
  nama_petugas: string;
  email: string;
  jumlah_transaksi: number;
  total_nominal_uang: string;
  total_berat_beras_kg: string;
  total_tunai: string;
  total_transfer: string;
}

export interface RekapPetugasHarianItem {
  tanggal: string;
  petugas_id: string;
  nama_petugas: string;
  jumlah_transaksi: number;
  total_nominal_uang: string;
  total_berat_beras_kg: string;
  total_tunai: string;
  total_transfer: string;
}

export interface RekapPetugasResponse {
  leaderboard: RekapPetugasLeaderboardItem[];
  harian: RekapPetugasHarianItem[];
}
