import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { AlertCircle, ExternalLink, ImageOff, Trash2, X } from 'lucide-react';
import { api, ApiError, resolveAssetUrl } from '../lib/api';
import { formatKg, formatRupiah, normalizeDecimalInput, toNumber } from '../lib/format';
import {
  ZISWAF_KATEGORI_LIST,
  type MetodePembayaran,
  type Transaksi,
} from '../types/api';

export function BuktiBayarModal({
  transaksi,
  onClose,
}: {
  transaksi: Transaksi;
  onClose: () => void;
}) {
  const [imgError, setImgError] = useState(false);
  const url = resolveAssetUrl(transaksi.bukti_bayar_path);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/60 p-6 backdrop-blur-xs">
      <div className="w-full max-w-2xl overflow-hidden rounded-2xl bg-white shadow-xl">
        <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
          <div>
            <h3 className="text-base font-bold text-slate-900">
              Bukti Transfer — {transaksi.kode_transaksi}
            </h3>
            <p className="text-xs text-slate-500">
              {transaksi.nama_muzakki_perwakilan} • Transfer {formatRupiah(transaksi.nominal_transfer)}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <div className="flex max-h-[70vh] items-center justify-center overflow-auto bg-slate-100 p-6">
          {url && !imgError ? (
            <img
              src={url}
              alt={`Bukti bayar ${transaksi.kode_transaksi}`}
              onError={() => setImgError(true)}
              className="max-h-[60vh] rounded-lg object-contain shadow-sm"
            />
          ) : (
            <div className="flex flex-col items-center gap-2 py-12 text-slate-500">
              <ImageOff className="h-10 w-10 text-slate-400" />
              <p className="text-sm font-medium">Gambar bukti bayar tidak dapat dimuat.</p>
            </div>
          )}
        </div>

        <div className="flex items-center justify-between border-t border-slate-200 px-6 py-3.5">
          {url ? (
            <a
              href={url}
              target="_blank"
              rel="noreferrer"
              className="inline-flex items-center gap-1.5 text-xs font-semibold text-emerald-700 hover:underline"
            >
              <ExternalLink className="h-3.5 w-3.5" />
              Buka Gambar Penuh di Tab Baru
            </a>
          ) : (
            <span />
          )}
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg border border-slate-300 bg-white px-4 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-50"
          >
            Tutup
          </button>
        </div>
      </div>
    </div>
  );
}

export function DeleteTransaksiModal({
  transaksi,
  onClose,
  onDeleted,
}: {
  transaksi: Transaksi;
  onClose: () => void;
  onDeleted: () => void;
}) {
  const [alasan, setAlasan] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleConfirm = async (e: FormEvent) => {
    e.preventDefault();
    const trimmed = alasan.trim();
    if (trimmed.length < 5) {
      setError('Alasan penghapusan wajib diisi minimal 5 karakter untuk audit log.');
      return;
    }

    setSubmitting(true);
    setError(null);
    try {
      await api.deleteTransaksi(transaksi.id, trimmed);
      onDeleted();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Gagal menghapus transaksi.');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/60 p-6 backdrop-blur-xs">
      <div className="w-full max-w-lg rounded-2xl bg-white shadow-xl">
        <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
          <div className="flex items-center gap-2.5 text-rose-700">
            <Trash2 className="h-5 w-5" />
            <h3 className="text-base font-bold">Hapus Transaksi</h3>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <form onSubmit={handleConfirm} className="space-y-4 p-6">
          <div className="rounded-xl border border-slate-200 bg-slate-50 p-4 text-xs text-slate-700">
            <p className="font-bold text-slate-900">
              {transaksi.kode_transaksi} — {transaksi.nama_muzakki_perwakilan}
            </p>
            <p className="mt-1">
              Total Uang: <span className="font-semibold">{formatRupiah(transaksi.total_nominal_uang)}</span>{' '}
              • Beras: <span className="font-semibold">{formatKg(transaksi.berat_fitrah_beras_kg)}</span>
            </p>
            <p className="mt-1 text-slate-500">
              Snapshot data sebelum dihapus akan dicatat otomatis ke tabel audit log.
            </p>
          </div>

          {error ? (
            <div className="flex items-start gap-2 rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-xs text-rose-800">
              <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          ) : null}

          <div>
            <label htmlFor="delete-alasan" className="mb-1.5 block text-xs font-semibold text-slate-700">
              Alasan Penghapusan <span className="text-rose-600">*</span>
            </label>
            <textarea
              id="delete-alasan"
              rows={3}
              required
              value={alasan}
              onChange={(e) => setAlasan(e.target.value)}
              placeholder="Contoh: Duplikasi input oleh petugas posko 2 pada shift malam"
              className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm outline-none focus:border-rose-500 focus:ring-2 focus:ring-rose-500/20"
            />
          </div>

          <div className="flex justify-end gap-2.5 pt-2">
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-50"
            >
              Batal
            </button>
            <button
              type="submit"
              disabled={submitting}
              className="rounded-xl bg-rose-600 px-4 py-2 text-xs font-semibold text-white hover:bg-rose-700 disabled:opacity-60"
            >
              {submitting ? 'Menghapus...' : 'Ya, Hapus & Catat Audit'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

export function EditTransaksiModal({
  transaksi,
  onClose,
  onUpdated,
}: {
  transaksi: Transaksi;
  onClose: () => void;
  onUpdated: () => void;
}) {
  const [namaPerwakilan, setNamaPerwakilan] = useState(transaksi.nama_muzakki_perwakilan);
  const [pilihan, setPilihan] = useState<string[]>(transaksi.pilihan_ziswaf ?? []);
  const [jumlahJiwaFitrah, setJumlahJiwaFitrah] = useState(String(transaksi.jumlah_jiwa_fitrah));
  const [namaFitrahText, setNamaFitrahText] = useState((transaksi.nama_muzakki_fitrah ?? []).join(', '));
  const [fitrahUang, setFitrahUang] = useState(String(toNumber(transaksi.nominal_fitrah_uang)));
  const [fitrahBeras, setFitrahBeras] = useState(String(toNumber(transaksi.berat_fitrah_beras_kg)));
  const [maal, setMaal] = useState(String(toNumber(transaksi.nominal_maal)));
  const [infaq, setInfaq] = useState(String(toNumber(transaksi.nominal_infaq)));
  const [wakaf, setWakaf] = useState(String(toNumber(transaksi.nominal_wakaf)));
  const [jumlahHariFidyah, setJumlahHariFidyah] = useState(String(transaksi.jumlah_hari_fidyah));
  const [namaFidyahText, setNamaFidyahText] = useState((transaksi.nama_muzakki_fidyah ?? []).join(', '));
  const [fidyah, setFidyah] = useState(String(toNumber(transaksi.nominal_fidyah)));
  const [metode, setMetode] = useState<MetodePembayaran>(transaksi.metode_pembayaran);
  const [tunai, setTunai] = useState(String(toNumber(transaksi.nominal_tunai)));
  const [transfer, setTransfer] = useState(String(toNumber(transaksi.nominal_transfer)));
  const [alasan, setAlasan] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const totalUang = useMemo(() => {
    return (
      toNumber(fitrahUang) +
      toNumber(maal) +
      toNumber(infaq) +
      toNumber(wakaf) +
      toNumber(fidyah)
    );
  }, [fitrahUang, maal, infaq, wakaf, fidyah]);

  // Otomatis sinkronkan nominal tunai/transfer ketika metode TUNAI atau TRANSFER
  useEffect(() => {
    if (metode === 'TUNAI') {
      setTunai(String(totalUang));
      setTransfer('0');
    } else if (metode === 'TRANSFER') {
      setTunai('0');
      setTransfer(String(totalUang));
    }
  }, [metode, totalUang]);

  const toggleKategori = (id: string) => {
    setPilihan((prev) => (prev.includes(id) ? prev.filter((k) => k !== id) : [...prev, id]));
  };

  const sumPembayaran = toNumber(tunai) + toNumber(transfer);
  const selisih = totalUang - sumPembayaran;

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);

    const trimmedAlasan = alasan.trim();
    if (trimmedAlasan.length < 5) {
      setError('Alasan perubahan wajib diisi minimal 5 karakter untuk audit log.');
      return;
    }

    if (Math.abs(selisih) > 0.001) {
      setError('Jumlah nominal tunai + transfer harus sama persis dengan total nominal uang.');
      return;
    }

    const parseNames = (raw: string) =>
      raw
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);

    setSubmitting(true);
    try {
      await api.updateTransaksi(transaksi.id, {
        tempat_tinggal: transaksi.tempat_tinggal,
        nama_muzakki_perwakilan: namaPerwakilan.trim(),
        pilihan_ziswaf: pilihan,
        jumlah_jiwa_fitrah: Math.max(0, Number.parseInt(jumlahJiwaFitrah || '0', 10) || 0),
        nama_muzakki_fitrah: parseNames(namaFitrahText),
        nominal_fitrah_uang: normalizeDecimalInput(fitrahUang),
        berat_fitrah_beras_kg: normalizeDecimalInput(fitrahBeras),
        nominal_maal: normalizeDecimalInput(maal),
        nominal_infaq: normalizeDecimalInput(infaq),
        nominal_wakaf: normalizeDecimalInput(wakaf),
        nama_muzakki_fidyah: parseNames(namaFidyahText),
        jumlah_hari_fidyah: Math.max(0, Number.parseInt(jumlahHariFidyah || '0', 10) || 0),
        nominal_fidyah: normalizeDecimalInput(fidyah),
        metode_pembayaran: metode,
        nominal_tunai: normalizeDecimalInput(tunai),
        nominal_transfer: normalizeDecimalInput(transfer),
        bukti_bayar_path: transaksi.bukti_bayar_path,
        alasan: trimmedAlasan,
      });
      onUpdated();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Gagal memperbarui transaksi.');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/60 p-6 backdrop-blur-xs">
      <div className="flex max-h-[90vh] w-full max-w-3xl flex-col overflow-hidden rounded-2xl bg-white shadow-xl">
        <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
          <div>
            <h3 className="text-base font-bold text-slate-900">
              Edit Transaksi — {transaksi.kode_transaksi}
            </h3>
            <p className="text-xs text-slate-500">
              Wilayah {transaksi.tempat_tinggal} • Perubahan dicatat ke audit log
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="flex-1 space-y-5 overflow-y-auto p-6">
          {error ? (
            <div className="flex items-start gap-2 rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-xs text-rose-800">
              <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          ) : null}

          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Nama Muzakki Perwakilan
              </label>
              <input
                type="text"
                required
                value={namaPerwakilan}
                onChange={(e) => setNamaPerwakilan(e.target.value)}
                className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm outline-none focus:border-emerald-500"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Kategori ZISWAF
              </label>
              <div className="flex flex-wrap gap-1.5 pt-1">
                {ZISWAF_KATEGORI_LIST.map((k) => {
                  const active = pilihan.includes(k.id);
                  return (
                    <button
                      key={k.id}
                      type="button"
                      onClick={() => toggleKategori(k.id)}
                      className={`rounded-lg px-2.5 py-1 text-xs font-semibold transition ${
                        active
                          ? 'bg-emerald-600 text-white'
                          : 'border border-slate-200 bg-slate-50 text-slate-600 hover:bg-slate-100'
                      }`}
                    >
                      {k.label}
                    </button>
                  );
                })}
              </div>
            </div>
          </div>

          {/* 5 Kategori */}
          <div className="grid grid-cols-1 gap-4 rounded-xl border border-slate-200 bg-slate-50/70 p-4 md:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Jumlah Jiwa Fitrah
              </label>
              <input
                type="number"
                min={0}
                value={jumlahJiwaFitrah}
                onChange={(e) => setJumlahJiwaFitrah(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Fitrah Uang (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                value={fitrahUang}
                onChange={(e) => setFitrahUang(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Fitrah Beras (kg)
              </label>
              <input
                type="number"
                min={0}
                step="0.01"
                value={fitrahBeras}
                onChange={(e) => setFitrahBeras(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>

            <div className="md:col-span-3">
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Daftar Nama Muzakki Fitrah (pisahkan dengan koma)
              </label>
              <input
                type="text"
                value={namaFitrahText}
                onChange={(e) => setNamaFitrahText(e.target.value)}
                placeholder="Ahmad, Siti, Budi"
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Zakat Maal (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                value={maal}
                onChange={(e) => setMaal(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Infaq / Shadaqah (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                value={infaq}
                onChange={(e) => setInfaq(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">Wakaf (Rp)</label>
              <input
                type="number"
                min={0}
                step="any"
                value={wakaf}
                onChange={(e) => setWakaf(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Jumlah Hari Fidyah
              </label>
              <input
                type="number"
                min={0}
                value={jumlahHariFidyah}
                onChange={(e) => setJumlahHariFidyah(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Nominal Fidyah (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                value={fidyah}
                onChange={(e) => setFidyah(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Nama Muzakki Fidyah
              </label>
              <input
                type="text"
                value={namaFidyahText}
                onChange={(e) => setNamaFidyahText(e.target.value)}
                placeholder="Pisahkan koma"
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm"
              />
            </div>
          </div>

          {/* Pembayaran */}
          <div className="grid grid-cols-1 gap-4 rounded-xl border border-emerald-200 bg-emerald-50/40 p-4 md:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Metode Pembayaran
              </label>
              <select
                value={metode}
                onChange={(e) => setMetode(e.target.value as MetodePembayaran)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm"
              >
                <option value="TUNAI">TUNAI</option>
                <option value="TRANSFER">TRANSFER</option>
                <option value="KOMBINASI">KOMBINASI</option>
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Nominal Tunai (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                disabled={metode === 'TRANSFER'}
                value={tunai}
                onChange={(e) => setTunai(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums disabled:bg-slate-100"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Nominal Transfer (Rp)
              </label>
              <input
                type="number"
                min={0}
                step="any"
                disabled={metode === 'TUNAI'}
                value={transfer}
                onChange={(e) => setTransfer(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm tabular-nums disabled:bg-slate-100"
              />
            </div>
            <div className="flex items-center justify-between text-xs md:col-span-3">
              <span className="font-semibold text-slate-700">
                Total Nominal Uang: <span className="text-emerald-700 tabular-nums">{formatRupiah(totalUang)}</span>
              </span>
              {Math.abs(selisih) > 0.001 ? (
                <span className="font-semibold text-rose-600 tabular-nums">
                  Selisih pembayaran: {formatRupiah(selisih)}
                </span>
              ) : (
                <span className="font-semibold text-emerald-700">Pembayaran seimbang</span>
              )}
            </div>
          </div>

          {/* Alasan Audit Log */}
          <div>
            <label htmlFor="edit-alasan" className="mb-1.5 block text-xs font-semibold text-slate-700">
              Alasan Perubahan (Audit Log) <span className="text-rose-600">*</span>
            </label>
            <textarea
              id="edit-alasan"
              rows={2}
              required
              value={alasan}
              onChange={(e) => setAlasan(e.target.value)}
              placeholder="Contoh: Koreksi nominal infaq sesuai bukti transfer yang diverifikasi bendahara"
              className="w-full rounded-xl border border-slate-300 px-3.5 py-2 text-sm outline-none focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/20"
            />
          </div>

          <div className="flex justify-end gap-2.5 border-t border-slate-100 pt-4">
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-50"
            >
              Batal
            </button>
            <button
              type="submit"
              disabled={submitting}
              className="rounded-xl bg-emerald-600 px-5 py-2 text-xs font-semibold text-white hover:bg-emerald-700 disabled:opacity-60"
            >
              {submitting ? 'Menyimpan...' : 'Simpan Perubahan'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
