import { useCallback, useEffect, useMemo, useState } from 'react';
import { Award, Banknote, CreditCard, FilterX, RefreshCw, Users, Wheat } from 'lucide-react';
import { api, ApiError } from '../lib/api';
import { formatDateLabel, formatKg, formatNumber, formatRupiah, toNumber } from '../lib/format';
import { EmptyState, ErrorBanner, LoadingSpinner } from '../components/States';
import type { RekapPetugasResponse } from '../types/api';

export function PetugasMonitoringPage() {
  const [tanggal, setTanggal] = useState('');
  const [selectedPetugasId, setSelectedPetugasId] = useState<string>('');
  const [data, setData] = useState<RekapPetugasResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await api.getRekapPetugas({
        tanggal: tanggal || undefined,
      });
      setData(res);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Gagal memuat monitoring petugas.');
    } finally {
      setLoading(false);
    }
  }, [tanggal]);

  useEffect(() => {
    void loadData();
  }, [loadData]);

  const leaderboard = data?.leaderboard ?? [];
  const harianAll = data?.harian ?? [];

  const filteredHarian = useMemo(() => {
    if (!selectedPetugasId) return harianAll;
    return harianAll.filter((row) => row.petugas_id === selectedPetugasId);
  }, [harianAll, selectedPetugasId]);

  const totals = useMemo(() => {
    let tunai = 0;
    let transfer = 0;
    let beras = 0;
    let transaksi = 0;
    for (const p of leaderboard) {
      tunai += toNumber(p.total_tunai);
      transfer += toNumber(p.total_transfer);
      beras += toNumber(p.total_berat_beras_kg);
      transaksi += p.jumlah_transaksi;
    }
    return { tunai, transfer, beras, transaksi };
  }, [leaderboard]);

  const selectedPetugasName =
    leaderboard.find((p) => p.petugas_id === selectedPetugasId)?.nama_petugas ?? '';

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">Monitoring Petugas</h1>
          <p className="mt-1 text-sm text-slate-500">
            Leaderboard kinerja dan rincian setoran harian per petugas untuk rekonsiliasi uang tunai shift
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs">
            <label htmlFor="mon-date" className="font-semibold text-slate-500">
              Tanggal Shift
            </label>
            <input
              id="mon-date"
              type="date"
              value={tanggal}
              onChange={(e) => setTanggal(e.target.value)}
              className="border-none bg-transparent text-xs font-medium text-slate-800 outline-none"
            />
          </div>

          {tanggal ? (
            <button
              type="button"
              onClick={() => setTanggal('')}
              className="rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-600 hover:bg-slate-100"
            >
              Semua Tanggal
            </button>
          ) : null}

          <button
            type="button"
            onClick={() => void loadData()}
            disabled={loading}
            className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-emerald-700 disabled:opacity-60"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} />
            Segarkan
          </button>
        </div>
      </div>

      {error ? <ErrorBanner message={error} onRetry={() => void loadData()} /> : null}

      {/* Ringkasan Rekonsiliasi Shift */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <div className="rounded-2xl border border-emerald-200 bg-emerald-50/70 p-5">
          <div className="flex items-center justify-between text-xs font-semibold uppercase tracking-wide text-emerald-800">
            <span>Total Setoran Tunai</span>
            <Banknote className="h-4 w-4 text-emerald-700" />
          </div>
          <p className="mt-2.5 text-2xl font-bold text-emerald-950 tabular-nums">
            {formatRupiah(totals.tunai)}
          </p>
          <p className="mt-1 text-xs text-emerald-700">Acuan serah terima kas tunai ke bendahara</p>
        </div>

        <div className="rounded-2xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-xs font-semibold uppercase tracking-wide text-slate-500">
            <span>Total Transfer</span>
            <CreditCard className="h-4 w-4 text-sky-600" />
          </div>
          <p className="mt-2.5 text-2xl font-bold text-slate-900 tabular-nums">
            {formatRupiah(totals.transfer)}
          </p>
          <p className="mt-1 text-xs text-slate-500">Cocokkan dengan mutasi rekening masjid</p>
        </div>

        <div className="rounded-2xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-xs font-semibold uppercase tracking-wide text-slate-500">
            <span>Total Beras Diterima</span>
            <Wheat className="h-4 w-4 text-amber-600" />
          </div>
          <p className="mt-2.5 text-2xl font-bold text-slate-900 tabular-nums">
            {formatKg(totals.beras)}
          </p>
          <p className="mt-1 text-xs text-slate-500">Fisik beras di gudang posko</p>
        </div>

        <div className="rounded-2xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-xs font-semibold uppercase tracking-wide text-slate-500">
            <span>Petugas Bertugas</span>
            <Users className="h-4 w-4 text-teal-600" />
          </div>
          <p className="mt-2.5 text-2xl font-bold text-slate-900 tabular-nums">
            {formatNumber(leaderboard.length)} orang
          </p>
          <p className="mt-1 text-xs text-slate-500">
            Total {formatNumber(totals.transaksi)} kwitansi tercatat
          </p>
        </div>
      </div>

      {loading ? (
        <div className="rounded-2xl border border-slate-200 bg-white">
          <LoadingSpinner label="Memuat data rekap petugas..." />
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-6 xl:grid-cols-12">
          {/* Leaderboard Petugas */}
          <section className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs xl:col-span-6">
            <div className="flex items-center justify-between border-b border-slate-200 px-5 py-4">
              <div className="flex items-center gap-2">
                <Award className="h-5 w-5 text-amber-500" />
                <div>
                  <h2 className="text-base font-bold text-slate-900">Leaderboard Petugas</h2>
                  <p className="text-xs text-slate-500">
                    Klik baris petugas untuk memfilter rincian setoran hariannya
                  </p>
                </div>
              </div>
            </div>

            {leaderboard.length === 0 ? (
              <div className="p-6">
                <EmptyState
                  title="Belum ada aktivitas petugas"
                  description="Data leaderboard akan terisi setelah ada transaksi yang dicatat petugas."
                />
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full border-collapse text-left text-sm">
                  <thead>
                    <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase text-slate-500">
                      <th className="px-4 py-3">#</th>
                      <th className="px-4 py-3">Petugas</th>
                      <th className="px-4 py-3 text-right">Kwitansi</th>
                      <th className="px-4 py-3 text-right">Tunai</th>
                      <th className="px-4 py-3 text-right">Transfer</th>
                      <th className="px-4 py-3 text-right">Beras</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-100">
                    {leaderboard.map((p, idx) => {
                      const isSelected = selectedPetugasId === p.petugas_id;
                      const rankColor =
                        idx === 0
                          ? 'bg-amber-100 text-amber-800'
                          : idx === 1
                            ? 'bg-slate-200 text-slate-700'
                            : idx === 2
                              ? 'bg-orange-100 text-orange-800'
                              : 'bg-slate-100 text-slate-500';

                      return (
                        <tr
                          key={p.petugas_id}
                          onClick={() =>
                            setSelectedPetugasId((cur) => (cur === p.petugas_id ? '' : p.petugas_id))
                          }
                          className={`cursor-pointer transition ${
                            isSelected ? 'bg-emerald-50/90' : 'hover:bg-slate-50'
                          }`}
                        >
                          <td className="px-4 py-3">
                            <span
                              className={`inline-flex h-6 w-6 items-center justify-center rounded-full text-xs font-bold ${rankColor}`}
                            >
                              {idx + 1}
                            </span>
                          </td>
                          <td className="px-4 py-3">
                            <p className="font-semibold text-slate-900">{p.nama_petugas}</p>
                            <p className="text-xs text-slate-500">{p.email}</p>
                          </td>
                          <td className="px-4 py-3 text-right font-semibold tabular-nums">
                            {formatNumber(p.jumlah_transaksi)}
                          </td>
                          <td className="px-4 py-3 text-right font-bold text-emerald-700 tabular-nums">
                            {formatRupiah(p.total_tunai)}
                          </td>
                          <td className="px-4 py-3 text-right text-slate-700 tabular-nums">
                            {formatRupiah(p.total_transfer)}
                          </td>
                          <td className="px-4 py-3 text-right text-amber-700 tabular-nums">
                            {formatKg(p.total_berat_beras_kg)}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </section>

          {/* Rincian Setoran Harian per Petugas */}
          <section className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs xl:col-span-6">
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-200 px-5 py-4">
              <div>
                <h2 className="text-base font-bold text-slate-900">
                  Rincian Setoran Harian per Petugas
                </h2>
                <p className="text-xs text-slate-500">
                  {selectedPetugasName
                    ? `Menampilkan setoran harian: ${selectedPetugasName}`
                    : 'Rekonsiliasi harian tunai, transfer, dan beras per petugas'}
                </p>
              </div>
              {selectedPetugasId ? (
                <button
                  type="button"
                  onClick={() => setSelectedPetugasId('')}
                  className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-slate-50 px-2.5 py-1 text-xs font-semibold text-slate-700 hover:bg-slate-100"
                >
                  <FilterX className="h-3.5 w-3.5" />
                  Tampilkan Semua
                </button>
              ) : null}
            </div>

            {filteredHarian.length === 0 ? (
              <div className="p-6">
                <EmptyState
                  title="Belum ada setoran harian"
                  description="Rincian setoran harian petugas akan tampil di sini sesuai filter tanggal."
                />
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full border-collapse text-left text-sm">
                  <thead>
                    <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase text-slate-500">
                      <th className="px-4 py-3">Tanggal</th>
                      <th className="px-4 py-3">Petugas</th>
                      <th className="px-4 py-3 text-right">Kwitansi</th>
                      <th className="px-4 py-3 text-right">Tunai (Shift)</th>
                      <th className="px-4 py-3 text-right">Transfer</th>
                      <th className="px-4 py-3 text-right">Beras</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-100">
                    {filteredHarian.map((row) => (
                      <tr key={`${row.tanggal}-${row.petugas_id}`} className="hover:bg-slate-50/70">
                        <td className="whitespace-nowrap px-4 py-3 text-xs font-semibold text-slate-700">
                          {formatDateLabel(row.tanggal)}
                        </td>
                        <td className="px-4 py-3 font-medium text-slate-900">{row.nama_petugas}</td>
                        <td className="px-4 py-3 text-right tabular-nums">
                          {formatNumber(row.jumlah_transaksi)}
                        </td>
                        <td className="px-4 py-3 text-right font-bold text-emerald-700 tabular-nums">
                          {formatRupiah(row.total_tunai)}
                        </td>
                        <td className="px-4 py-3 text-right text-slate-700 tabular-nums">
                          {formatRupiah(row.total_transfer)}
                        </td>
                        <td className="px-4 py-3 text-right text-amber-700 tabular-nums">
                          {formatKg(row.total_berat_beras_kg)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        </div>
      )}
    </div>
  );
}
