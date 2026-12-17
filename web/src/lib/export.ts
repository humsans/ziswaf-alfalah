import { formatDateTime, toNumber } from './format';
import type { Transaksi } from '../types/api';

interface ExportRow {
  'Kode Kwitansi': string;
  'Tanggal (WIB)': string;
  Wilayah: string;
  'Nama Muzakki Perwakilan': string;
  'Kategori ZISWAF': string;
  'Jiwa Fitrah': number;
  'Nama Muzakki Fitrah': string;
  'Fitrah Uang (Rp)': number;
  'Fitrah Beras (kg)': number;
  'Zakat Maal (Rp)': number;
  'Infaq/Shadaqah (Rp)': number;
  'Wakaf (Rp)': number;
  'Hari Fidyah': number;
  'Nama Muzakki Fidyah': string;
  'Fidyah (Rp)': number;
  'Total Uang (Rp)': number;
  'Metode Pembayaran': string;
  'Tunai (Rp)': number;
  'Transfer (Rp)': number;
  Petugas: string;
  'Bukti Bayar': string;
}

function mapRows(items: Transaksi[]): ExportRow[] {
  return items.map((t) => ({
    'Kode Kwitansi': t.kode_transaksi,
    'Tanggal (WIB)': formatDateTime(t.tanggal_transaksi),
    Wilayah: t.tempat_tinggal,
    'Nama Muzakki Perwakilan': t.nama_muzakki_perwakilan,
    'Kategori ZISWAF': (t.pilihan_ziswaf ?? []).join(', '),
    'Jiwa Fitrah': t.jumlah_jiwa_fitrah,
    'Nama Muzakki Fitrah': (t.nama_muzakki_fitrah ?? []).join(', '),
    'Fitrah Uang (Rp)': toNumber(t.nominal_fitrah_uang),
    'Fitrah Beras (kg)': toNumber(t.berat_fitrah_beras_kg),
    'Zakat Maal (Rp)': toNumber(t.nominal_maal),
    'Infaq/Shadaqah (Rp)': toNumber(t.nominal_infaq),
    'Wakaf (Rp)': toNumber(t.nominal_wakaf),
    'Hari Fidyah': t.jumlah_hari_fidyah,
    'Nama Muzakki Fidyah': (t.nama_muzakki_fidyah ?? []).join(', '),
    'Fidyah (Rp)': toNumber(t.nominal_fidyah),
    'Total Uang (Rp)': toNumber(t.total_nominal_uang),
    'Metode Pembayaran': t.metode_pembayaran,
    'Tunai (Rp)': toNumber(t.nominal_tunai),
    'Transfer (Rp)': toNumber(t.nominal_transfer),
    Petugas: t.nama_petugas ?? '-',
    'Bukti Bayar': t.bukti_bayar_path ?? '',
  }));
}

function fileStamp(): string {
  const now = new Date();
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}-${pad(now.getHours())}${pad(now.getMinutes())}`;
}

export async function exportTransaksiExcel(items: Transaksi[]): Promise<void> {
  const XLSX = await import('xlsx');
  const rows = mapRows(items);
  const worksheet = XLSX.utils.json_to_sheet(rows);
  const workbook = XLSX.utils.book_new();
  XLSX.utils.book_append_sheet(workbook, worksheet, 'Laporan ZISWAF');
  XLSX.writeFile(workbook, `laporan-ziswaf-alfalah-${fileStamp()}.xlsx`);
}

function escapeCSVCell(value: string | number): string {
  const str = String(value);
  if (/[",\r\n]/.test(str)) {
    return `"${str.replace(/"/g, '""')}"`;
  }
  return str;
}

export function exportTransaksiCSV(items: Transaksi[]): void {
  const rows = mapRows(items);
  if (rows.length === 0) return;

  const headers = Object.keys(rows[0]) as Array<keyof ExportRow>;
  const lines = [
    headers.map(escapeCSVCell).join(','),
    ...rows.map((row) => headers.map((h) => escapeCSVCell(row[h])).join(',')),
  ];

  // UTF-8 BOM agar Excel di Windows membaca karakter dan angka dengan rapi
  const blob = new Blob(['\uFEFF' + lines.join('\r\n')], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = `laporan-ziswaf-alfalah-${fileStamp()}.csv`;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}
