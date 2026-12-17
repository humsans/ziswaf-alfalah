import { memo, useCallback, useEffect, useMemo, useState } from 'react';
import {
  Banknote,
  Building2,
  Coins,
  CreditCard,
  HandHeart,
  HeartHandshake,
  RefreshCw,
  Scale,
  Users,
  Wallet,
  Wheat,
} from 'lucide-react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { api, ApiError } from '../lib/api';
import {
  formatCompactRupiah,
  formatDateLabel,
  formatKg,
  formatNumber,
  formatRupiah,
  toNumber,
} from '../lib/format';
import { EmptyState, ErrorBanner, SkeletonCard } from '../components/States';
import type { RekapHarianItem, RekapPerRTItem, RekapSummary } from '../types/api';

interface HarianChartPoint {
  tanggal: string;
  label: string;
  uang: number;
  tunai: number;
  transfer: number;
  beras: number;
  jiwa: number;
  transaksi: number;
}

interface RTChartPoint {
  wilayah: string;
  jiwa: number;
  transaksi: number;
  uang: number;
  beras: number;
}

const UangHarianChart = memo(function UangHarianChart({ data }: { data: HarianChartPoint[] }) {
  if (data.length === 0) {
    return (
      <EmptyState
        title="Belum ada data penerimaan uang harian"
        description="Grafik histogram penerimaan uang akan muncul otomatis setelah petugas mencatat transaksi."
      />
    );
  }

  return (
    <div className="h-72 w-full">
      <ResponsiveContainer width="100%" height="100%">
        <BarChart data={data} margin={{ top: 8, right: 16, left: 8, bottom: 4 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} />
          <XAxis dataKey="label" tick={{ fontSize: 12, fill: '#475569' }} axisLine={{ stroke: '#cbd5e1' }} />
          <YAxis
            tickFormatter={(v: number) => formatCompactRupiah(v)}
            tick={{ fontSize: 12, fill: '#475569' }}
            axisLine={false}
            tickLine={false}
            width={72}
          />
          <Tooltip
            content={({ active, payload }) => {
              if (!active || !payload?.length) return null;
              const p = payload[0].payload as HarianChartPoint;
              return (
                <div className="rounded-xl border border-slate-200 bg-white p-3 text-xs shadow-lg">
                  <p className="font-semibold text-slate-900">{p.label}</p>
                  <p className="mt-1.5 text-emerald-700 font-bold tabular-nums">
                    Total: {formatRupiah(p.uang)}
                  </p>
                  <p className="text-slate-600 tabular-nums">Tunai: {formatRupiah(p.tunai)}</p>
                  <p className="text-slate-600 tabular-nums">Transfer: {formatRupiah(p.transfer)}</p>
                  <p className="mt-1 text-slate-500">{formatNumber(p.transaksi)} kwitansi</p>
                </div>
              );
            }}
          />
          <Bar dataKey="uang" name="Total Uang" fill="#059669" radius={[6, 6, 0, 0]} maxBarSize={44} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
});

const BerasHarianChart = memo(function BerasHarianChart({ data }: { data: HarianChartPoint[] }) {
  if (data.length === 0) {
    return (
      <EmptyState
        title="Belum ada data penerimaan beras harian"
        description="Grafik histogram beras (kg) akan tampil setelah transaksi zakat fitrah beras tercatat."
      />
    );
  }

  return (
    <div className="h-72 w-full">
      <ResponsiveContainer width="100%" height="100%">
        <BarChart data={data} margin={{ top: 8, right: 16, left: 4, bottom: 4 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} />
          <XAxis dataKey="label" tick={{ fontSize: 12, fill: '#475569' }} axisLine={{ stroke: '#cbd5e1' }} />
          <YAxis
            tickFormatter={(v: number) => `${v} kg`}
            tick={{ fontSize: 12, fill: '#475569' }}
            axisLine={false}
            tickLine={false}
            width={60}
          />
          <Tooltip
            content={({ active, payload }) => {
              if (!active || !payload?.length) return null;
              const p = payload[0].payload as HarianChartPoint;
              return (
                <div className="rounded-xl border border-slate-200 bg-white p-3 text-xs shadow-lg">
                  <p className="font-semibold text-slate-900">{p.label}</p>
                  <p className="mt-1.5 font-bold text-amber-700 tabular-nums">
                    Total Beras: {formatKg(p.beras)}
                  </p>
                  <p className="text-slate-600 tabular-nums">
                    Jiwa Fitrah: {formatNumber(p.jiwa)} jiwa
                  </p>
                </div>
              );
            }}
          />
          <Bar dataKey="beras" name="Beras (kg)" fill="#d97706" radius={[6, 6, 0, 0]} maxBarSize={44} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
});

const JiwaPerRTChart = memo(function JiwaPerRTChart({ data }: { data: RTChartPoint[] }) {
  const hasAny = data.some((d) => d.jiwa > 0 || d.transaksi > 0);
  if (data.length === 0 || !hasAny) {
    return (
      <EmptyState
        title="Belum ada data jiwa muzakki per RT"
        description="Distribusi jumlah jiwa zakat fitrah dari RT 01–RT 12 dan UMUM akan tampil di sini."
      />
    );
  }

  return (
    <div className="h-[440px] w-full">
      <ResponsiveContainer width="100%" height="100%">
        <BarChart
          data={data}
          layout="vertical"
          margin={{ top: 6, right: 24, left: 16, bottom: 6 }}
        >
          <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" horizontal={false} />
          <XAxis
            type="number"
            allowDecimals={false}
            tick={{ fontSize: 12, fill: '#475569' }}
            axisLine={{ stroke: '#cbd5e1' }}
          />
          <YAxis
            type="category"
            dataKey="wilayah"
            width={68}
            tick={{ fontSize: 12, fontWeight: 600, fill: '#334155' }}
            axisLine={false}
            tickLine={false}
          />
          <Tooltip
            content={({ active, payload }) => {
              if (!active || !payload?.length) return null;
              const p = payload[0].payload as RTChartPoint;
              return (
                <div className="rounded-xl border border-slate-200 bg-white p-3 text-xs shadow-lg">
                  <p className="font-semibold text-slate-900">{p.wilayah}</p>
                  <p className="mt-1.5 font-bold text-teal-700 tabular-nums">
                    Jumlah Jiwa Fitrah: {formatNumber(p.jiwa)} jiwa
                  </p>
                  <p className="text-slate-600 tabular-nums">
                    Total Kwitansi: {formatNumber(p.transaksi)}
                  </p>
                  <p className="text-slate-600 tabular-nums">Total Uang: {formatRupiah(p.uang)}</p>
                  <p className="text-slate-600 tabular-nums">Total Beras: {formatKg(p.beras)}</p>
                </div>
              );
            }}
          />
          <Bar
            dataKey="jiwa"
            name="Jumlah Jiwa Muzakki"
            fill="#0d9488"
            radius={[0, 6, 6, 0]}
            barSize={22}
          />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
});

export function DashboardPage() {
  const [startDate, setStartDate] = useState('');
  const [endDate, setEndDate] = useState('');
  const [summary, setSummary] = useState<RekapSummary | null>(null);
  const [harian, setHarian] = useState<RekapHarianItem[]>([]);
  const [perRT, setPerRT] = useState<RekapPerRTItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [lastUpdated, setLastUpdated] = useState<Date | null>(null);

  const loadData = useCallback(
    async (silent = false) => {
      if (silent) {
        setRefreshing(true);
      } else {
        setLoading(true);
      }
      setError(null);

      const params = {
        start_date: startDate || undefined,
        end_date: endDate || undefined,
      };

      try {
        // Paralelisasi seluruh endpoint rekap independen (eliminasi waterfall)
        const [sumRes, harRes, rtRes] = await Promise.all([
          api.getRekapSummary(params),
          api.getRekapHarian(params),
          api.getRekapPerRT(params),
        ]);
        setSummary(sumRes);
        setHarian(harRes);
        setPerRT(rtRes);
        setLastUpdated(new Date());
      } catch (err) {
        setError(
          err instanceof ApiError ? err.message : 'Gagal memuat ringkasan data dashboard.',
        );
      } finally {
        setLoading(false);
        setRefreshing(false);
      }
    },
    [startDate, endDate],
  );

  useEffect(() => {
    void loadData(false);
  }, [loadData]);

  // Auto-refresh setiap 30 detik untuk pemantauan real-time posko
  useEffect(() => {
    const timer = window.setInterval(() => {
      void loadData(true);
    }, 30_000);
    return () => window.clearInterval(timer);
  }, [loadData]);

  const harianPoints = useMemo<HarianChartPoint[]>(
    () =>
      harian.map((item) => ({
        tanggal: item.tanggal,
        label: formatDateLabel(item.tanggal),
        uang: toNumber(item.total_nominal_uang),
        tunai: toNumber(item.total_tunai),
        transfer: toNumber(item.total_transfer),
        beras: toNumber(item.total_berat_beras_kg),
        jiwa: item.total_jiwa_fitrah,
        transaksi: item.jumlah_transaksi,
      })),
    [harian],
  );

  const rtPoints = useMemo<RTChartPoint[]>(
    () =>
      perRT.map((item) => ({
        wilayah: item.tempat_tinggal,
        jiwa: item.total_jiwa_fitrah,
        transaksi: item.jumlah_transaksi,
        uang: toNumber(item.total_nominal_uang),
        beras: toNumber(item.total_berat_beras_kg),
      })),
    [perRT],
  );

  const totalUangNum = toNumber(summary?.total_nominal_uang);
  const tunaiPct = totalUangNum > 0 ? Math.round((toNumber(summary?.total_tunai) / totalUangNum) * 100) : 0;
  const transferPct = totalUangNum > 0 ? Math.round((toNumber(summary?.total_transfer) / totalUangNum) * 100) : 0;

  return (
    <div className="space-y-6">
      {/* Header & Filter Bar */}
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">Dashboard Utama ZISWAF</h1>
          <p className="mt-1 text-sm text-slate-500">
            Ringkasan real-time penerimaan Masjid Al Falah Sariasih
            {lastUpdated ? (
              <span className="ml-2 text-xs text-slate-400">
                • Diperbarui {lastUpdated.toLocaleTimeString('id-ID')}
              </span>
            ) : null}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs">
            <label htmlFor="dash-start" className="font-semibold text-slate-500">
              Dari
            </label>
            <input
              id="dash-start"
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              className="border-none bg-transparent text-xs font-medium text-slate-800 outline-none"
            />
            <span className="text-slate-300">|</span>
            <label htmlFor="dash-end" className="font-semibold text-slate-500">
              Sampai
            </label>
            <input
              id="dash-end"
              type="date"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
              className="border-none bg-transparent text-xs font-medium text-slate-800 outline-none"
            />
          </div>

          {startDate || endDate ? (
            <button
              type="button"
              onClick={() => {
                setStartDate('');
                setEndDate('');
              }}
              className="rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-600 hover:bg-slate-100"
            >
              Reset
            </button>
          ) : null}

          <button
            type="button"
            onClick={() => void loadData(true)}
            disabled={refreshing || loading}
            className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-emerald-700 disabled:opacity-60"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${refreshing ? 'animate-spin' : ''}`} />
            Segarkan
          </button>
        </div>
      </div>

      {error ? <ErrorBanner message={error} onRetry={() => void loadData(false)} /> : null}

      {/* Kartu Ringkasan Utama */}
      {loading ? (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-4">
          <SkeletonCard />
          <SkeletonCard />
          <SkeletonCard />
          <SkeletonCard />
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-4">
          <div className="rounded-2xl border border-emerald-200/80 bg-gradient-to-br from-emerald-600 to-teal-700 p-5 text-white shadow-sm">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase tracking-wide text-emerald-100">
                Total Penerimaan Uang
              </span>
              <Wallet className="h-5 w-5 text-emerald-100" />
            </div>
            <p className="mt-3 text-2xl font-bold tabular-nums">
              {formatRupiah(summary?.total_nominal_uang)}
            </p>
            <p className="mt-1.5 text-xs text-emerald-100">
              {formatNumber(summary?.total_transaksi)} kwitansi tercatat
            </p>
          </div>

          <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase tracking-wide text-slate-500">
                Total Beras Zakat
              </span>
              <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-amber-50 text-amber-600">
                <Wheat className="h-4 w-4" />
              </div>
            </div>
            <p className="mt-3 text-2xl font-bold text-slate-900 tabular-nums">
              {formatKg(summary?.total_berat_beras_kg)}
            </p>
            <p className="mt-1.5 text-xs text-slate-500">
              Total jiwa fitrah: <span className="font-semibold text-slate-700">{formatNumber(summary?.total_jiwa_fitrah)} jiwa</span>
            </p>
          </div>

          <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase tracking-wide text-slate-500">
                Total Tunai
              </span>
              <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600">
                <Banknote className="h-4 w-4" />
              </div>
            </div>
            <p className="mt-3 text-2xl font-bold text-slate-900 tabular-nums">
              {formatRupiah(summary?.total_tunai)}
            </p>
            <p className="mt-1.5 text-xs text-slate-500">{tunaiPct}% dari total penerimaan uang</p>
          </div>

          <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase tracking-wide text-slate-500">
                Total Transfer
              </span>
              <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-sky-50 text-sky-600">
                <CreditCard className="h-4 w-4" />
              </div>
            </div>
            <p className="mt-3 text-2xl font-bold text-slate-900 tabular-nums">
              {formatRupiah(summary?.total_transfer)}
            </p>
            <p className="mt-1.5 text-xs text-slate-500">{transferPct}% dari total penerimaan uang</p>
          </div>
        </div>
      )}

      {/* Rincian 5 Kategori ZISWAF */}
      <div>
        <h2 className="mb-3 text-sm font-bold uppercase tracking-wider text-slate-500">
          Rincian 5 Kategori ZISWAF
        </h2>
        {loading ? (
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-5">
            <SkeletonCard />
            <SkeletonCard />
            <SkeletonCard />
            <SkeletonCard />
            <SkeletonCard />
          </div>
        ) : (
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-5">
            <div className="rounded-xl border border-slate-200 bg-white p-4">
              <div className="flex items-center gap-2 text-xs font-semibold text-emerald-700">
                <Users className="h-4 w-4" />
                Zakat Fitrah
              </div>
              <p className="mt-2.5 text-lg font-bold text-slate-900 tabular-nums">
                {formatRupiah(summary?.total_fitrah_uang)}
              </p>
              <p className="mt-1 text-xs text-slate-500 tabular-nums">
                + {formatKg(summary?.total_fitrah_beras_kg)} • {formatNumber(summary?.total_jiwa_fitrah)} jiwa
              </p>
            </div>

            <div className="rounded-xl border border-slate-200 bg-white p-4">
              <div className="flex items-center gap-2 text-xs font-semibold text-teal-700">
                <Coins className="h-4 w-4" />
                Zakat Maal
              </div>
              <p className="mt-2.5 text-lg font-bold text-slate-900 tabular-nums">
                {formatRupiah(summary?.total_maal)}
              </p>
              <p className="mt-1 text-xs text-slate-500">Harta / penghasilan</p>
            </div>

            <div className="rounded-xl border border-slate-200 bg-white p-4">
              <div className="flex items-center gap-2 text-xs font-semibold text-sky-700">
                <HandHeart className="h-4 w-4" />
                Infaq / Shadaqah
              </div>
              <p className="mt-2.5 text-lg font-bold text-slate-900 tabular-nums">
                {formatRupiah(summary?.total_infaq)}
              </p>
              <p className="mt-1 text-xs text-slate-500">Dana operasional &amp; sosial</p>
            </div>

            <div className="rounded-xl border border-slate-200 bg-white p-4">
              <div className="flex items-center gap-2 text-xs font-semibold text-indigo-700">
                <Building2 className="h-4 w-4" />
                Wakaf
              </div>
              <p className="mt-2.5 text-lg font-bold text-slate-900 tabular-nums">
                {formatRupiah(summary?.total_wakaf)}
              </p>
              <p className="mt-1 text-xs text-slate-500">Pengembangan masjid</p>
            </div>

            <div className="rounded-xl border border-slate-200 bg-white p-4">
              <div className="flex items-center gap-2 text-xs font-semibold text-amber-700">
                <HeartHandshake className="h-4 w-4" />
                Fidyah
              </div>
              <p className="mt-2.5 text-lg font-bold text-slate-900 tabular-nums">
                {formatRupiah(summary?.total_fidyah)}
              </p>
              <p className="mt-1 text-xs text-slate-500 tabular-nums">
                {formatNumber(summary?.total_hari_fidyah)} hari fidyah
              </p>
            </div>
          </div>
        )}
      </div>

      {/* Grafik Analitik Harian (2 Kolom Desktop) */}
      <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
        <section className="rounded-2xl border border-slate-200 bg-white p-6 shadow-2xs">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h3 className="text-base font-bold text-slate-900">Histogram Penerimaan Uang Harian</h3>
              <p className="text-xs text-slate-500">Total uang masuk per hari (Tunai + Transfer)</p>
            </div>
            <span className="rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-emerald-700">
              IDR
            </span>
          </div>
          {loading ? (
            <div className="h-72 animate-pulse rounded-xl bg-slate-100" />
          ) : (
            <UangHarianChart data={harianPoints} />
          )}
        </section>

        <section className="rounded-2xl border border-slate-200 bg-white p-6 shadow-2xs">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h3 className="text-base font-bold text-slate-900">Histogram Penerimaan Beras Harian</h3>
              <p className="text-xs text-slate-500">Akumulasi berat beras zakat fitrah per hari</p>
            </div>
            <span className="inline-flex items-center gap-1 rounded-lg bg-amber-50 px-2.5 py-1 text-xs font-semibold text-amber-700">
              <Scale className="h-3.5 w-3.5" />
              kg
            </span>
          </div>
          {loading ? (
            <div className="h-72 animate-pulse rounded-xl bg-slate-100" />
          ) : (
            <BerasHarianChart data={harianPoints} />
          )}
        </section>
      </div>

      {/* Grafik Batang Horizontal Jumlah Jiwa per RT */}
      <section className="rounded-2xl border border-slate-200 bg-white p-6 shadow-2xs">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
          <div>
            <h3 className="text-base font-bold text-slate-900">
              Distribusi Jumlah Jiwa Muzakki per Wilayah (RT 01–RT 12 &amp; UMUM)
            </h3>
            <p className="text-xs text-slate-500">
              Perbandingan jumlah jiwa zakat fitrah yang tercatat di setiap RT dan warga UMUM
            </p>
          </div>
          <span className="rounded-lg bg-teal-50 px-2.5 py-1 text-xs font-semibold text-teal-700">
            Total {formatNumber(summary?.total_jiwa_fitrah)} Jiwa
          </span>
        </div>
        {loading ? (
          <div className="h-96 animate-pulse rounded-xl bg-slate-100" />
        ) : (
          <JiwaPerRTChart data={rtPoints} />
        )}
      </section>
    </div>
  );
}
