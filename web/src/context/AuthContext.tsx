import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { api, setUnauthorizedHandler } from '../lib/api';
import { clearStoredAuth, getStoredAuth, setStoredAuth } from '../lib/storage';
import type { User } from '../types/api';

interface AuthContextValue {
  user: User | null;
  token: string | null;
  isLoading: boolean;
  isAdmin: boolean;
  login: (email: string, password: string) => Promise<User>;
  logout: () => void;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(() => getStoredAuth()?.user ?? null);
  const [token, setToken] = useState<string | null>(() => getStoredAuth()?.token ?? null);
  const [isLoading, setIsLoading] = useState<boolean>(() => Boolean(getStoredAuth()?.token));

  const logout = useCallback(() => {
    clearStoredAuth();
    setUser(null);
    setToken(null);
  }, []);

  useEffect(() => {
    setUnauthorizedHandler(logout);
    return () => setUnauthorizedHandler(null);
  }, [logout]);

  useEffect(() => {
    const stored = getStoredAuth();
    if (!stored?.token) {
      setIsLoading(false);
      return;
    }

    let cancelled = false;
    api
      .me()
      .then((freshUser) => {
        if (cancelled) return;
        setUser(freshUser);
        setStoredAuth({
          token: stored.token,
          expiresAt: stored.expiresAt,
          user: freshUser,
        });
      })
      .catch(() => {
        if (cancelled) return;
        clearStoredAuth();
        setUser(null);
        setToken(null);
      })
      .finally(() => {
        if (!cancelled) setIsLoading(false);
      });

    return () => {
      cancelled = true;
    };
  }, []);

  const login = useCallback(async (email: string, password: string) => {
    const res = await api.login(email, password);
    setStoredAuth({
      token: res.token,
      expiresAt: res.expires_at,
      user: res.user,
    });
    setToken(res.token);
    setUser(res.user);
    return res.user;
  }, []);

  const value = useMemo<AuthContextValue>(
    () => ({
      user,
      token,
      isLoading,
      isAdmin: user?.role === 'ADMIN',
      login,
      logout,
    }),
    [user, token, isLoading, login, logout],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth harus digunakan di dalam AuthProvider');
  }
  return ctx;
}
