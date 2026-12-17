import { clearStoredAuth, getStoredAuth } from './storage';
import type {
  LoginResponse,
  RekapHarianItem,
  RekapPerRTItem,
  RekapPetugasResponse,
  RekapSummary,
  TarifAcuan,
  Transaksi,
  TransaksiListResponse,
  UpdateTransaksiPayload,
  User,
  UserRole,
} from '../types/api';

const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL as string | undefined)?.replace(/\/+$/, '') ?? '';

export class ApiError extends Error {
  status: number;

  constructor(status: number, message: string) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

type UnauthorizedHandler = () => void;
let onUnauthorized: UnauthorizedHandler | null = null;

export function setUnauthorizedHandler(handler: UnauthorizedHandler | null): void {
  onUnauthorized = handler;
}

export function resolveAssetUrl(relativePath: string | null | undefined): string {
  if (!relativePath) return '';
  if (/^https?:\/\//i.test(relativePath)) return relativePath;
  const normalized = relativePath.startsWith('/') ? relativePath : `/${relativePath}`;
  return `${API_BASE_URL}${normalized}`;
}

async function request<T>(path: string, init: RequestInit = {}): Promise<T> {
  const auth = getStoredAuth();
  const headers = new Headers(init.headers);
  if (!headers.has('Accept')) {
    headers.set('Accept', 'application/json');
  }
  if (init.body && !(init.body instanceof FormData) && !headers.has('Content-Type')) {
    headers.set('Content-Type', 'application/json');
  }
  if (auth?.token && !headers.has('Authorization')) {
    headers.set('Authorization', `Bearer ${auth.token}`);
  }

  let response: Response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, {
      ...init,
      headers,
    });
  } catch {
    throw new ApiError(0, 'Tidak dapat terhubung ke server API. Periksa koneksi jaringan Anda.');
  }

  let payload: unknown = null;
  const text = await response.text();
  if (text) {
    try {
      payload = JSON.parse(text);
    } catch {
      payload = { error: text };
    }
  }

  if (!response.ok) {
    const errMsg =
      (payload && typeof payload === 'object' && 'error' in payload && typeof (payload as { error: unknown }).error === 'string'
        ? (payload as { error: string }).error
        : null) ?? `Permintaan gagal (HTTP ${response.status})`;

    if (response.status === 401 && path !== '/api/auth/login') {
      clearStoredAuth();
      onUnauthorized?.();
    }
    throw new ApiError(response.status, errMsg);
  }

  return payload as T;
}

function buildQuery(params: Record<string, string | number | undefined | null>): string {
  const qs = new URLSearchParams();
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== null && String(v).trim() !== '') {
      qs.set(k, String(v).trim());
    }
  }
  const str = qs.toString();
  return str ? `?${str}` : '';
}

export const api = {
  login(email: string, password: string): Promise<LoginResponse> {
    return request<LoginResponse>('/api/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    });
  },

  me(): Promise<User> {
    return request<User>('/api/auth/me');
  },

  getRekapSummary(params?: { tanggal?: string; start_date?: string; end_date?: string }): Promise<RekapSummary> {
    return request<RekapSummary>(`/api/rekap/summary${buildQuery(params ?? {})}`);
  },

  async getRekapHarian(params?: { start_date?: string; end_date?: string }): Promise<RekapHarianItem[]> {
    const res = await request<{ data: RekapHarianItem[] }>(`/api/rekap/harian${buildQuery(params ?? {})}`);
    return res.data ?? [];
  },

  async getRekapPerRT(params?: { tanggal?: string; start_date?: string; end_date?: string }): Promise<RekapPerRTItem[]> {
    const res = await request<{ data: RekapPerRTItem[] }>(`/api/rekap/per-rt${buildQuery(params ?? {})}`);
    return res.data ?? [];
  },

  getRekapPetugas(params?: {
    tanggal?: string;
    start_date?: string;
    end_date?: string;
    petugas_id?: string;
  }): Promise<RekapPetugasResponse> {
    return request<RekapPetugasResponse>(`/api/rekap/petugas${buildQuery(params ?? {})}`);
  },

  listTransaksi(params: {
    tanggal?: string;
    tempat_tinggal?: string;
    metode_pembayaran?: string;
    petugas_id?: string;
    search?: string;
    page?: number;
    limit?: number;
  }): Promise<TransaksiListResponse> {
    return request<TransaksiListResponse>(`/api/transaksi${buildQuery(params)}`);
  },

  updateTransaksi(id: string, payload: UpdateTransaksiPayload): Promise<Transaksi> {
    return request<Transaksi>(`/api/transaksi/${encodeURIComponent(id)}`, {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
  },

  deleteTransaksi(id: string, alasan: string): Promise<{ message: string }> {
    const qs = buildQuery({ alasan });
    return request<{ message: string }>(`/api/transaksi/${encodeURIComponent(id)}${qs}`, {
      method: 'DELETE',
      body: JSON.stringify({ alasan }),
    });
  },

  getTarifAcuan(): Promise<TarifAcuan> {
    return request<TarifAcuan>('/api/tarif-acuan');
  },

  updateTarifAcuan(payload: {
    fitrah_uang_per_jiwa: string;
    fitrah_beras_per_jiwa_kg: string;
    fidyah_uang_per_hari: string;
  }): Promise<TarifAcuan> {
    return request<TarifAcuan>('/api/tarif-acuan', {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
  },

  async listUsers(): Promise<User[]> {
    const res = await request<{ data: User[] }>('/api/users');
    return res.data ?? [];
  },

  createUser(payload: {
    email: string;
    nama: string;
    password: string;
    role: UserRole;
  }): Promise<User> {
    return request<User>('/api/users', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  updateUserStatus(id: string, isActive: boolean): Promise<User> {
    return request<User>(`/api/users/${encodeURIComponent(id)}/status`, {
      method: 'PATCH',
      body: JSON.stringify({ is_active: isActive }),
    });
  },
};
