import type { User } from '../types/api';

const STORAGE_KEY = 'ziswaf_alfalah_auth_v1';

export interface StoredAuth {
  token: string;
  expiresAt: string;
  user: User;
}

let memoryCache: StoredAuth | null | undefined;

export function getStoredAuth(): StoredAuth | null {
  if (memoryCache !== undefined) {
    return memoryCache;
  }
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) {
      memoryCache = null;
      return null;
    }
    const parsed = JSON.parse(raw) as StoredAuth;
    if (!parsed?.token || !parsed?.user?.id) {
      memoryCache = null;
      return null;
    }
    if (parsed.expiresAt && new Date(parsed.expiresAt).getTime() <= Date.now()) {
      clearStoredAuth();
      return null;
    }
    memoryCache = parsed;
    return parsed;
  } catch {
    memoryCache = null;
    return null;
  }
}

export function setStoredAuth(auth: StoredAuth): void {
  memoryCache = auth;
  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(auth));
  } catch {
    // Ignore storage quota / private mode errors; memory cache still works
  }
}

export function clearStoredAuth(): void {
  memoryCache = null;
  try {
    window.localStorage.removeItem(STORAGE_KEY);
  } catch {
    // Ignore
  }
}
