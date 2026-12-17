import { useCallback, useEffect, useState, type FormEvent } from 'react';
import {
  CheckCircle2,
  Coins,
  Plus,
  Save,
  ShieldCheck,
  UserCheck,
  UserPlus,
  Users,
  X,
} from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { api, ApiError } from '../lib/api';
import { formatDateTime, formatKg, formatRupiah, normalizeDecimalInput, toNumber } from '../lib/format';
import { EmptyState, ErrorBanner, LoadingSpinner } from '../components/States';
import type { TarifAcuan, User, UserRole } from '../types/api';

export function PengaturanPage() {
  const { user: currentUser } = useAuth();

  // Tarif state
  const [tarif, setTarif] = useState<TarifAcuan | null>(null);
  const [fitrahUang, setFitrahUang] = useState('');
  const [fitrahBeras, setFitrahBeras] = useState('');
  const [fidyahHari, setFidyahHari] = useState('');
  const [savingTarif, setSavingTarif] = useState(false);
  const [tarifNotice, setTarifNotice] = useState<string | null>(null);
  const [tarifError, setTarifError] = useState<string | null>(null);

  // Users state
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [togglingId, setTogglingId] = useState<string | null>(null);
  const [userActionError, setUserActionError] = useState<string | null>(null);

  // Create user modal state
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [newNama, setNewNama] = useState('');
  const [newEmail, setNewEmail] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [newRole, setNewRole] = useState<UserRole>('PETUGAS');
  const [creatingUser, setCreatingUser] = useState(false);
  const [createError, setCreateError] = useState<string | null>(null);

  const loadAll = useCallback(async () => {
    setLoading(true);
    setLoadError(null);
    try {
      const [tarifRes, usersRes] = await Promise.all([api.getTarifAcuan(), api.listUsers()]);
      setTarif(tarifRes);
      setFitrahUang(String(toNumber(tarifRes.fitrah_uang_per_jiwa)));
      setFitrahBeras(String(toNumber(tarifRes.fitrah_beras_per_jiwa_kg)));
      setFidyahHari(String(toNumber(tarifRes.fidyah_uang_per_hari)));
      setUsers(usersRes);
    } catch (err) {
      setLoadError(err instanceof ApiError ? err.message : 'Gagal memuat pengaturan sistem.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadAll();
  }, [loadAll]);

  const handleSaveTarif = async (e: FormEvent) => {
    e.preventDefault();
    setTarifError(null);
    setTarifNotice(null);

    if (toNumber(fitrahUang) <= 0 || toNumber(fitrahBeras) <= 0 || toNumber(fidyahHari) <= 0) {
      setTarifError('Semua nilai tarif acuan harus lebih besar dari 0.');
      return;
    }

    setSavingTarif(true);
    try {
      const updated = await api.updateTarifAcuan({
        fitrah_uang_per_jiwa: normalizeDecimalInput(fitrahUang),
        fitrah_beras_per_jiwa_kg: normalizeDecimalInput(fitrahBeras),
        fidyah_uang_per_hari: normalizeDecimalInput(fidyahHari),
      });
      setTarif(updated);
      setFitrahUang(String(toNumber(updated.fitrah_uang_per_jiwa)));
      setFitrahBeras(String(toNumber(updated.fitrah_beras_per_jiwa_kg)));
      setFidyahHari(String(toNumber(updated.fidyah_uang_per_hari)));
      setTarifNotice('Tarif acuan berhasil diperbarui dan akan otomatis dipakai aplikasi mobile petugas.');
    } catch (err) {
      setTarifError(err instanceof ApiError ? err.message : 'Gagal menyimpan tarif acuan.');
    } finally {
      setSavingTarif(false);
    }
  };

  const handleCreateUser = async (e: FormEvent) => {
    e.preventDefault();
    setCreateError(null);

    if (!newNama.trim() || !newEmail.trim() || newPassword.length < 6) {
      setCreateError('Nama, email valid, dan password minimal 6 karakter wajib diisi.');
      return;
    }

    setCreatingUser(true);
    try {
      const created = await api.createUser({
        nama: newNama.trim(),
        email: newEmail.trim().toLowerCase(),
        password: newPassword,
        role: newRole,
      });
      setUsers((prev) => [...prev, created]);
      setShowCreateModal(false);
      setNewNama('');
      setNewEmail('');
      setNewPassword('');
      setNewRole('PETUGAS');
    } catch (err) {
      setCreateError(err instanceof ApiError ? err.message : 'Gagal menambahkan akun baru.');
    } finally {
      setCreatingUser(false);
    }
  };

  const handleToggleStatus = async (target: User) => {
    setUserActionError(null);
    setTogglingId(target.id);
    try {
      const updated = await api.updateUserStatus(target.id, !target.is_active);
      setUsers((prev) => prev.map((u) => (u.id === updated.id ? updated : u)));
    } catch (err) {
      setUserActionError(err instanceof ApiError ? err.message : 'Gagal mengubah status akun.');
    } finally {
      setTogglingId(null);
    }
  };

  if (loading) {
    return (
      <div className="rounded-2xl border border-slate-200 bg-white">
        <LoadingSpinner label="Memuat pengaturan tarif & manajemen akun..." />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">Pengaturan DKM (ADMIN)</h1>
        <p className="mt-1 text-sm text-slate-500">
          Kelola tarif acuan default zakat fitrah/fidyah dan manajemen akun petugas lapangan
        </p>
      </div>

      {loadError ? <ErrorBanner message={loadError} onRetry={() => void loadAll()} /> : null}

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-12">
        {/* Form Tarif Acuan */}
        <section className="rounded-2xl border border-slate-200 bg-white p-6 shadow-2xs xl:col-span-5">
          <div className="flex items-center gap-2.5 border-b border-slate-100 pb-4">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-emerald-50 text-emerald-700">
              <Coins className="h-5 w-5" />
            </div>
            <div>
              <h2 className="text-base font-bold text-slate-900">Tarif Acuan ZISWAF</h2>
              <p className="text-xs text-slate-500">
                Nilai default auto-hitung (tetap bisa di-override manual di aplikasi petugas)
              </p>
            </div>
          </div>

          {tarif ? (
            <div className="mt-4 rounded-xl bg-slate-50 p-3.5 text-xs text-slate-600">
              <p className="font-semibold text-slate-800">Tarif Aktif Saat Ini:</p>
              <p className="mt-1 tabular-nums">
                Fitrah Uang: <span className="font-semibold">{formatRupiah(tarif.fitrah_uang_per_jiwa)}/jiwa</span> •
                Beras: <span className="font-semibold">{formatKg(tarif.fitrah_beras_per_jiwa_kg)}/jiwa</span> •
                Fidyah: <span className="font-semibold">{formatRupiah(tarif.fidyah_uang_per_hari)}/hari</span>
              </p>
              <p className="mt-1 text-[11px] text-slate-400">
                Terakhir diubah: {formatDateTime(tarif.updated_at)}
              </p>
            </div>
          ) : null}

          {tarifNotice ? (
            <div className="mt-4 flex items-start gap-2 rounded-xl border border-emerald-200 bg-emerald-50 px-3.5 py-2.5 text-xs text-emerald-800">
              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
              <span>{tarifNotice}</span>
            </div>
          ) : null}

          {tarifError ? (
            <div className="mt-4">
              <ErrorBanner message={tarifError} />
            </div>
          ) : null}

          <form onSubmit={handleSaveTarif} className="mt-5 space-y-4">
            <div>
              <label
                htmlFor="tarif-fitrah-uang"
                className="mb-1.5 block text-xs font-semibold text-slate-700"
              >
                Zakat Fitrah Uang per Jiwa (Rp)
              </label>
              <input
                id="tarif-fitrah-uang"
                type="number"
                min={1}
                step="any"
                required
                value={fitrahUang}
                onChange={(e) => setFitrahUang(e.target.value)}
                className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm tabular-nums outline-none focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/20"
              />
            </div>

            <div>
              <label
                htmlFor="tarif-fitrah-beras"
                className="mb-1.5 block text-xs font-semibold text-slate-700"
              >
                Zakat Fitrah Beras per Jiwa (kg)
              </label>
              <input
                id="tarif-fitrah-beras"
                type="number"
                min={0.1}
                step="0.01"
                required
                value={fitrahBeras}
                onChange={(e) => setFitrahBeras(e.target.value)}
                className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm tabular-nums outline-none focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/20"
              />
            </div>

            <div>
              <label
                htmlFor="tarif-fidyah"
                className="mb-1.5 block text-xs font-semibold text-slate-700"
              >
                Tarif Fidyah per Hari (Rp)
              </label>
              <input
                id="tarif-fidyah"
                type="number"
                min={1}
                step="any"
                required
                value={fidyahHari}
                onChange={(e) => setFidyahHari(e.target.value)}
                className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm tabular-nums outline-none focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/20"
              />
            </div>

            <button
              type="submit"
              disabled={savingTarif}
              className="inline-flex w-full items-center justify-center gap-2 rounded-xl bg-emerald-600 px-4 py-2.5 text-sm font-semibold text-white shadow-xs transition hover:bg-emerald-700 disabled:opacity-60"
            >
              <Save className="h-4 w-4" />
              {savingTarif ? 'Menyimpan Tarif...' : 'Simpan Tarif Acuan'}
            </button>
          </form>
        </section>

        {/* Manajemen Akun Petugas & Admin */}
        <section className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs xl:col-span-7">
          <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 px-6 py-4">
            <div className="flex items-center gap-2.5">
              <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-sky-50 text-sky-700">
                <Users className="h-5 w-5" />
              </div>
              <div>
                <h2 className="text-base font-bold text-slate-900">Manajemen Akun Petugas</h2>
                <p className="text-xs text-slate-500">
                  Total {users.length} akun terdaftar ({users.filter((u) => u.is_active).length} aktif)
                </p>
              </div>
            </div>

            <button
              type="button"
              onClick={() => {
                setCreateError(null);
                setShowCreateModal(true);
              }}
              className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-emerald-700"
            >
              <Plus className="h-4 w-4" />
              Tambah Akun
            </button>
          </div>

          {userActionError ? (
            <div className="p-4 pb-0">
              <ErrorBanner message={userActionError} />
            </div>
          ) : null}

          {users.length === 0 ? (
            <div className="p-6">
              <EmptyState
                title="Belum ada akun terdaftar"
                description="Tambahkan akun petugas lapangan atau admin pengurus melalui tombol Tambah Akun."
              />
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full border-collapse text-left text-sm">
                <thead>
                  <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase text-slate-500">
                    <th className="px-5 py-3">Nama &amp; Email</th>
                    <th className="px-4 py-3">Role</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-5 py-3 text-right">Aksi</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {users.map((u) => {
                    const isSelf = currentUser?.id === u.id;
                    const busy = togglingId === u.id;

                    return (
                      <tr key={u.id} className="hover:bg-slate-50/70">
                        <td className="px-5 py-3.5">
                          <p className="font-semibold text-slate-900">
                            {u.nama}
                            {isSelf ? (
                              <span className="ml-1.5 rounded bg-slate-100 px-1.5 py-0.5 text-[10px] font-semibold text-slate-500">
                                Anda
                              </span>
                            ) : null}
                          </p>
                          <p className="text-xs text-slate-500">{u.email}</p>
                        </td>
                        <td className="px-4 py-3.5">
                          <span
                            className={`inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-bold ${
                              u.role === 'ADMIN'
                                ? 'bg-emerald-100 text-emerald-800'
                                : 'bg-sky-100 text-sky-800'
                            }`}
                          >
                            {u.role === 'ADMIN' ? (
                              <ShieldCheck className="h-3.5 w-3.5" />
                            ) : (
                              <UserCheck className="h-3.5 w-3.5" />
                            )}
                            {u.role}
                          </span>
                        </td>
                        <td className="px-4 py-3.5">
                          <span
                            className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                              u.is_active
                                ? 'bg-emerald-50 text-emerald-700'
                                : 'bg-slate-100 text-slate-500'
                            }`}
                          >
                            <span
                              className={`h-1.5 w-1.5 rounded-full ${
                                u.is_active ? 'bg-emerald-500' : 'bg-slate-400'
                              }`}
                            />
                            {u.is_active ? 'Aktif' : 'Nonaktif'}
                          </span>
                        </td>
                        <td className="px-5 py-3.5 text-right">
                          <button
                            type="button"
                            disabled={isSelf || busy}
                            onClick={() => void handleToggleStatus(u)}
                            title={
                              isSelf
                                ? 'Tidak dapat menonaktifkan akun sendiri'
                                : u.is_active
                                  ? 'Nonaktifkan akun ini'
                                  : 'Aktifkan kembali akun ini'
                            }
                            className={`rounded-lg border px-3 py-1.5 text-xs font-semibold transition disabled:cursor-not-allowed disabled:opacity-45 ${
                              u.is_active
                                ? 'border-rose-200 bg-white text-rose-600 hover:bg-rose-50'
                                : 'border-emerald-200 bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
                            }`}
                          >
                            {busy
                              ? 'Memproses...'
                              : u.is_active
                                ? 'Nonaktifkan'
                                : 'Aktifkan'}
                          </button>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </section>
      </div>

      {/* Modal Tambah Akun */}
      {showCreateModal ? (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/60 p-6 backdrop-blur-xs">
          <div className="w-full max-w-md rounded-2xl bg-white shadow-xl">
            <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
              <div className="flex items-center gap-2 text-slate-900">
                <UserPlus className="h-5 w-5 text-emerald-600" />
                <h3 className="text-base font-bold">Tambah Akun Baru</h3>
              </div>
              <button
                type="button"
                onClick={() => setShowCreateModal(false)}
                className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <form onSubmit={handleCreateUser} className="space-y-4 p-6">
              {createError ? <ErrorBanner message={createError} /> : null}

              <div>
                <label htmlFor="new-nama" className="mb-1 block text-xs font-semibold text-slate-700">
                  Nama Lengkap
                </label>
                <input
                  id="new-nama"
                  type="text"
                  required
                  value={newNama}
                  onChange={(e) => setNewNama(e.target.value)}
                  placeholder="Contoh: Ust. Hendra Wijaya"
                  className="w-full rounded-xl border border-slate-300 px-3.5 py-2 text-sm outline-none focus:border-emerald-500"
                />
              </div>

              <div>
                <label htmlFor="new-email" className="mb-1 block text-xs font-semibold text-slate-700">
                  Email Login
                </label>
                <input
                  id="new-email"
                  type="email"
                  required
                  value={newEmail}
                  onChange={(e) => setNewEmail(e.target.value)}
                  placeholder="petugas1@alfalah.local"
                  className="w-full rounded-xl border border-slate-300 px-3.5 py-2 text-sm outline-none focus:border-emerald-500"
                />
              </div>

              <div>
                <label htmlFor="new-pass" className="mb-1 block text-xs font-semibold text-slate-700">
                  Password (minimal 6 karakter)
                </label>
                <input
                  id="new-pass"
                  type="password"
                  minLength={6}
                  required
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full rounded-xl border border-slate-300 px-3.5 py-2 text-sm outline-none focus:border-emerald-500"
                />
              </div>

              <div>
                <label htmlFor="new-role" className="mb-1 block text-xs font-semibold text-slate-700">
                  Peran (Role)
                </label>
                <select
                  id="new-role"
                  value={newRole}
                  onChange={(e) => setNewRole(e.target.value as UserRole)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm outline-none focus:border-emerald-500"
                >
                  <option value="PETUGAS">PETUGAS (Input &amp; Rekap Posko)</option>
                  <option value="ADMIN">ADMIN (Bendahara / Pengurus Penuh)</option>
                </select>
              </div>

              <div className="flex justify-end gap-2.5 pt-2">
                <button
                  type="button"
                  onClick={() => setShowCreateModal(false)}
                  className="rounded-xl border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-50"
                >
                  Batal
                </button>
                <button
                  type="submit"
                  disabled={creatingUser}
                  className="rounded-xl bg-emerald-600 px-4 py-2 text-xs font-semibold text-white hover:bg-emerald-700 disabled:opacity-60"
                >
                  {creatingUser ? 'Menyimpan...' : 'Buat Akun'}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}
    </div>
  );
}
