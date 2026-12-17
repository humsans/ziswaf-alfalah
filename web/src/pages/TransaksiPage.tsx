import { useCallback, useEffect, useState } from 'react';
import {
  ChevronLeft,
  ChevronRight,
  Download,
  FileSpreadsheet,
  Image as ImageIcon,
  Pencil,
  RefreshCw,
  Search,
  Trash2,
  X,
} from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { api, ApiError } from '../lib/api';
import { exportTransaksiCSV, exportTransaksiExcel } from '../lib/export';
import { formatDateTime, formatKg, formatNumber, formatRupiah, toNumber } from '../lib/format';
import { EmptyState, ErrorBanner, LoadingSpinner } from '../components/States';
import {
  BuktiBayarModal,
  DeleteTransaksiModal,
  EditTransaksiModal,
} from '../components/TransaksiModals';
import { WILAYAH_LIST, type Transaksi, type TransaksiListResponse } from '../types/api';

const PAGE_LIMIT = 20;

const METODE_BADGE: Record<string, string> = {
  TUNAI: 'bg-emerald-50 text-emerald-700 ring-emerald-200',
  TRANSFER: 'bg-sky-50 text-sky-700 ring-sky-200',
  KOMBINASI: 'bg-violet-50 text-violet-700 ring-violet-200',
};

export function TransaksiPage() {
  const { isAdmin } = useAuth();

  const [tanggal, setTanggal] = useState('');
  const [tempatTinggal, setTempatTinggal] = useState('');
  const [metode, setMetode] = useState('');
  const [searchInput, setSearchInput] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [page, setPage] = useState(1);

  const [result, setResult] = useState<TransaksiListResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [exporting, setExporting] = useState<'xlsx' | 'csv' | null>(null);
  const [exportError, setExportError] = useState<string | null>(null);

  const [previewBukti, setPreviewBukti] = useState<Transaksi | null>(null);
  const [editingItem, setEditingItem] = useState<Transaksi | null>(null);
  const [deletingItem, setDeletingItem] = useState<Transaksi | null>(null);

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedSearch(searchInput.trim());
      setPage(1);
    }, 350);
    return () => window.clearTimeout(timer);
  }, [searchInput]);

  const fetchList = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.listTransaksi({
        tanggal: tanggal || undefined,
        tempat_tinggal: tempatTinggal || undefined,
        metode_pembayaran: metode || undefined,
        search: debouncedSearch || undefined,
        page,
        limit: PAGE_LIMIT,
      });
      setResult(res);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Gagal memuat daftar transaksi.');
    } finally {
      setLoading(false);
    }
  }, [tanggal, tempatTinggal, metode, debouncedSearch, page]);

  useEffect(() => {
    void fetchList();
  }, [fetchList]);

  const fetchAllFilteredForExport = async (): Promise<Transaksi[]> => {
    const all: Transaksi[] = [];
    let currentPage = 1;
    let totalPages = 1;

    while (currentPage <= totalPages && currentPage <= 50) {
      const res = await api.listTransaksi({
        tanggal: tanggal || undefined,
        tempat_tinggal: tempatTinggal || undefined,
        metode_pembayaran: metode || undefined,
        search: debouncedSearch || undefined,
        page: currentPage,
        limit: 100,
      });
      all.push(...res.data);
      totalPages = res.total_pages || 1;
      currentPage++;
    }
    return all;
  };

  const handleExport = async (kind: 'xlsx' | 'csv') => {
    setExporting(kind);
    setExportError(null);
    try {
      const rows = await fetchAllFilteredForExport();
      if (rows.length === 0) {
        setExportError('Tidak ada data transaksi yang sesuai filter untuk diexport.');
        return;
      }
      if (kind === 'xlsx') {
        await exportTransaksiExcel(rows);
      } else {
        exportTransaksiCSV(rows);
      }
    } catch (err) {
      setExportError(err instanceof ApiError ? err.message : 'Gagal mengekspor data transaksi.');
    } finally {
      setExporting(null);
    }
  };

  const hasFilters = Boolean(tanggal || tempatTinggal || metode || searchInput);
  const resetFilters = () => {
    setTanggal('');
    setTempatTinggal('');
    setMetode('');
    setSearchInput('');
    setDebouncedSearch('');
    setPage(1);
  };

  const items = result?.data ?? [];

  return (
    <div className="space-y-6">
      {/* Header & Export */}
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">Data Transaksi ZISWAF</h1>
          <p className="mt-1 text-sm text-slate-500">
            Riwayat kwitansi penerimaan, verifikasi bukti transfer, dan export laporan bendahara
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <button
            type="button"
            onClick={() => void handleExport('csv')}
            disabled={exporting !== null}
            className="inline-flex items-center gap-1.5 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 shadow-2xs transition hover:bg-slate-50 disabled:opacity-60"
          >
            <Download className="h-3.5 w-3.5" />
            {exporting === 'csv' ? 'Menyiapkan CSV...' : 'Export CSV'}
          </button>

          <button
            type="button"
            onClick={() => void handleExport('xlsx')}
            disabled={exporting !== null}
            className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-emerald-700 disabled:opacity-60"
          >
            <FileSpreadsheet className="h-3.5 w-3.5" />
            {exporting === 'xlsx' ? 'Menyiapkan Excel...' : 'Export Excel (.xlsx)'}
          </button>
        </div>
      </div>

      {/* Filter Bar */}
      <div className="rounded-2xl border border-slate-200 bg-white p-4 shadow-2xs">
        <div className="grid grid-cols-1 gap-3 md:grid-cols-12">
          <div className="relative md:col-span-4">
            <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={searchInput}
              onChange={(e) => setSearchInput(e.target.value)}
              placeholder="Cari kode kwitansi atau nama muzakki..."
              className="w-full rounded-xl border border-slate-300 bg-white py-2 pr-3 pl-9 text-sm outline-none focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/15"
            />
          </div>

          <div className="md:col-span-2">
            <input
              type="date"
              aria-label="Filter tanggal"
              value={tanggal}
              onChange={(e) => {
                setTanggal(e.target.value);
                setPage(1);
              }}
              className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm outline-none focus:border-emerald-500"
            />
          </div>

          <div className="md:col-span-2">
            <select
              aria-label="Filter wilayah"
              value={tempatTinggal}
              onChange={(e) => {
                setTempatTinggal(e.target.value);
                setPage(1);
              }}
              className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm outline-none focus:border-emerald-500"
            >
              <option value="">Semua Wilayah</option>
              {WILAYAH_LIST.map((w) => (
                <option key={w} value={w}>
                  {w}
                </option>
              ))}
            </select>
          </div>

          <div className="md:col-span-2">
            <select
              aria-label="Filter metode pembayaran"
              value={metode}
              onChange={(e) => {
                setMetode(e.target.value);
                setPage(1);
              }}
              className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm outline-none focus:border-emerald-500"
            >
              <option value="">Semua Metode</option>
              <option value="TUNAI">TUNAI</option>
              <option value="TRANSFER">TRANSFER</option>
              <option value="KOMBINASI">KOMBINASI</option>
            </select>
          </div>

          <div className="flex items-center justify-end gap-2 md:col-span-2">
            {hasFilters ? (
              <button
                type="button"
                onClick={resetFilters}
                className="inline-flex items-center gap-1 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2 text-xs font-semibold text-slate-600 hover:bg-slate-100"
              >
                <X className="h-3.5 w-3.5" />
                Reset
              </button>
            ) : null}
            <button
              type="button"
              onClick={() => void fetchList()}
              className="inline-flex items-center gap-1 rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-50"
              title="Muat ulang data"
            >
              <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} />
            </button>
          </div>
        </div>
      </div>

      {exportError ? <ErrorBanner message={exportError} /> : null}
      {error ? <ErrorBanner message={error} onRetry={() => void fetchList()} /> : null}

      {/* Tabel Transaksi */}
      <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs">
        {loading ? (
          <LoadingSpinner label="Memuat data transaksi..." />
        ) : items.length === 0 ? (
          <div className="p-6">
            <EmptyState
              title="Tidak ada transaksi ditemukan"
              description={
                hasFilters
                  ? 'Coba ubah atau reset filter tanggal, wilayah, metode pembayaran, atau kata kunci pencarian.'
                  : 'Belum ada transaksi ZISWAF yang dicatat oleh petugas posko.'
              }
            />
          </div>
        ) : (
          <>
            <div className="overflow-x-auto">
              <table className="w-full border-collapse text-left text-sm">
                <thead>
                  <tr className="border-b border-slate-200 bg-slate-50/90 text-xs font-semibold uppercase tracking-wider text-slate-500">
                    <th className="px-4 py-3.5">Kwitansi &amp; Waktu</th>
                    <th className="px-4 py-3.5">Wilayah</th>
                    <th className="px-4 py-3.5">Muzakki &amp; Rincian ZISWAF</th>
                    <th className="px-4 py-3.5 text-right">Beras</th>
                    <th className="px-4 py-3.5 text-right">Nominal Uang</th>
                    <th className="px-4 py-3.5">Petugas</th>
                    <th className="px-4 py-3.5 text-center">Bukti</th>
                    {isAdmin ? <th className="px-4 py-3.5 text-right">Aksi</th> : null}
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {items.map((t) => {
                    const hasFitrahUang = toNumber(t.nominal_fitrah_uang) > 0;
                    const hasMaal = toNumber(t.nominal_maal) > 0;
                    const hasInfaq = toNumber(t.nominal_infaq) > 0;
                    const hasWakaf = toNumber(t.nominal_wakaf) > 0;
                    const hasFidyah = toNumber(t.nominal_fidyah) > 0;

                    return (
                      <tr key={t.id} className="align-top transition hover:bg-slate-50/70">
                        <td className="whitespace-nowrap px-4 py-3.5">
                          <p className="font-mono text-xs font-bold text-emerald-800">
                            {t.kode_transaksi}
                          </p>
                          <p className="mt-0.5 text-xs text-slate-500">
                            {formatDateTime(t.tanggal_transaksi)}
                          </p>
                        </td>

                        <td className="whitespace-nowrap px-4 py-3.5">
                          <span className="inline-flex rounded-lg bg-slate-100 px-2.5 py-1 text-xs font-semibold text-slate-700">
                            {t.tempat_tinggal}
                          </span>
                        </td>

                        <td className="min-w-[260px] px-4 py-3.5">
                          <p className="font-semibold text-slate-900">
                            {t.nama_muzakki_perwakilan}
                          </p>
                          <div className="mt-1.5 flex flex-wrap gap-1.5 text-[11px]">
                            {hasFitrahUang || t.jumlah_jiwa_fitrah > 0 ? (
                              <span className="rounded-md bg-emerald-50 px-2 py-0.5 font-medium text-emerald-800">
                                Fitrah ({t.jumlah_jiwa_fitrah} jiwa): {formatRupiah(t.nominal_fitrah_uang)}
                              </span>
                            ) : null}
                            {hasMaal ? (
                              <span className="rounded-md bg-teal-50 px-2 py-0.5 font-medium text-teal-800">
                                Maal: {formatRupiah(t.nominal_maal)}
                              </span>
                            ) : null}
                            {hasInfaq ? (
                              <span className="rounded-md bg-sky-50 px-2 py-0.5 font-medium text-sky-800">
                                Infaq: {formatRupiah(t.nominal_infaq)}
                              </span>
                            ) : null}
                            {hasWakaf ? (
                              <span className="rounded-md bg-indigo-50 px-2 py-0.5 font-medium text-indigo-800">
                                Wakaf: {formatRupiah(t.nominal_wakaf)}
                              </span>
                            ) : null}
                            {hasFidyah ? (
                              <span className="rounded-md bg-amber-50 px-2 py-0.5 font-medium text-amber-800">
                                Fidyah ({t.jumlah_hari_fidyah} hr): {formatRupiah(t.nominal_fidyah)}
                              </span>
                            ) : null}
                          </div>
                        </td>

                        <td className="whitespace-nowrap px-4 py-3.5 text-right tabular-nums">
                          {toNumber(t.berat_fitrah_beras_kg) > 0 ? (
                            <span className="font-semibold text-amber-700">
                              {formatKg(t.berat_fitrah_beras_kg)}
                            </span>
                          ) : (
                            <span className="text-slate-400">—</span>
                          )}
                        </td>

                        <td className="whitespace-nowrap px-4 py-3.5 text-right">
                          <p className="font-bold text-slate-900 tabular-nums">
                            {formatRupiah(t.total_nominal_uang)}
                          </p>
                          <div className="mt-1 flex items-center justify-end gap-1.5">
                            <span
                              className={`inline-flex rounded-md px-1.5 py-0.5 text-[10px] font-bold ring-1 ${
                                METODE_BADGE[t.metode_pembayaran] ?? 'bg-slate-100 text-slate-700'
                              }`}
                            >
                              {t.metode_pembayaran}
                            </span>
                          </div>
                          {t.metode_pembayaran === 'KOMBINASI' ? (
                            <p className="mt-1 text-[11px] text-slate-500 tabular-nums">
                              T: {formatRupiah(t.nominal_tunai)} • TF: {formatRupiah(t.nominal_transfer)}
                            </p>
                          ) : null}
                        </td>

                        <td className="whitespace-nowrap px-4 py-3.5 text-xs text-slate-700">
                          {t.nama_petugas || '—'}
                        </td>

                        <td className="whitespace-nowrap px-4 py-3.5 text-center">
                          {t.bukti_bayar_path ? (
                            <button
                              type="button"
                              onClick={() => setPreviewBukti(t)}
                              className="inline-flex items-center gap-1 rounded-lg border border-sky-200 bg-sky-50 px-2.5 py-1 text-xs font-semibold text-sky-700 transition hover:bg-sky-100"
                            >
                              <ImageIcon className="h-3.5 w-3.5" />
                              Lihat
                            </button>
                          ) : (
                            <span className="text-xs text-slate-400">—</span>
                          )}
                        </td>

                        {isAdmin ? (
                          <td className="whitespace-nowrap px-4 py-3.5 text-right">
                            <div className="inline-flex items-center gap-1.5">
                              <button
                                type="button"
                                onClick={() => setEditingItem(t)}
                                className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-xs font-semibold text-slate-700 transition hover:border-emerald-300 hover:bg-emerald-50 hover:text-emerald-700"
                              >
                                <Pencil className="h-3.5 w-3.5" />
                                Edit
                              </button>
                              <button
                                type="button"
                                onClick={() => setDeletingItem(t)}
                                className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-xs font-semibold text-rose-600 transition hover:border-rose-300 hover:bg-rose-50"
                              >
                                <Trash2 className="h-3.5 w-3.5" />
                                Hapus
                              </button>
                            </div>
                          </td>
                        ) : null}
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>

            {/* Pagination Footer */}
            <div className="flex flex-wrap items-center justify-between gap-4 border-t border-slate-200 bg-slate-50/60 px-5 py-3.5 text-xs text-slate-600">
              <p>
                Menampilkan <span className="font-semibold text-slate-900">{items.length}</span> dari{' '}
                <span className="font-semibold text-slate-900">
                  {formatNumber(result?.total ?? 0)}
                </span>{' '}
                transaksi
              </p>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  disabled={page <= 1}
                  onClick={() => setPage((p) => Math.max(1, p - 1))}
                  className="inline-flex items-center gap-1 rounded-lg border border-slate-300 bg-white px-3 py-1.5 font-semibold text-slate-700 hover:bg-slate-50 disabled:cursor-not-allowed disabled:opacity-50"
                >
                  <ChevronLeft className="h-3.5 w-3.5" />
                  Sebelumnya
                </button>
                <span className="px-2 font-semibold text-slate-800">
                  Halaman {result?.page ?? 1} / {Math.max(1, result?.total_pages ?? 1)}
                </span>
                <button
                  type="button"
                  disabled={page >= (result?.total_pages ?? 1)}
                  onClick={() => setPage((p) => p + 1)}
                  className="inline-flex items-center gap-1 rounded-lg border border-slate-300 bg-white px-3 py-1.5 font-semibold text-slate-700 hover:bg-slate-50 disabled:cursor-not-allowed disabled:opacity-50"
                >
                  Berikutnya
                  <ChevronRight className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          </>
        )}
      </div>

      {/* Modals */}
      {previewBukti ? (
        <BuktiBayarModal transaksi={previewBukti} onClose={() => setPreviewBukti(null)} />
      ) : null}

      {editingItem ? (
        <EditTransaksiModal
          transaksi={editingItem}
          onClose={() => setEditingItem(null)}
          onUpdated={() => {
            setEditingItem(null);
            void fetchList();
          }}
        />
      ) : null}

      {deletingItem ? (
        <DeleteTransaksiModal
          transaksi={deletingItem}
          onClose={() => setDeletingItem(null)}
          onDeleted={() => {
            setDeletingItem(null);
            void fetchList();
          }}
        />
      ) : null}
    </div>
  );
}
