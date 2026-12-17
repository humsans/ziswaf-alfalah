import { lazy, Suspense } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AuthProvider } from './context/AuthContext';
import { DesktopLayout } from './components/DesktopLayout';
import { RequireAdmin, RequireAuth } from './components/ProtectedRoute';
import { LoadingSpinner } from './components/States';
import { LoginPage } from './pages/LoginPage';

const DashboardPage = lazy(() =>
  import('./pages/DashboardPage').then((m) => ({ default: m.DashboardPage })),
);
const TransaksiPage = lazy(() =>
  import('./pages/TransaksiPage').then((m) => ({ default: m.TransaksiPage })),
);
const PetugasMonitoringPage = lazy(() =>
  import('./pages/PetugasMonitoringPage').then((m) => ({ default: m.PetugasMonitoringPage })),
);
const PengaturanPage = lazy(() =>
  import('./pages/PengaturanPage').then((m) => ({ default: m.PengaturanPage })),
);

export function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/login" element={<LoginPage />} />

          <Route element={<RequireAuth />}>
            <Route element={<DesktopLayout />}>
              <Route
                index
                element={
                  <Suspense fallback={<LoadingSpinner label="Memuat dashboard..." />}>
                    <DashboardPage />
                  </Suspense>
                }
              />
              <Route
                path="transaksi"
                element={
                  <Suspense fallback={<LoadingSpinner label="Memuat data transaksi..." />}>
                    <TransaksiPage />
                  </Suspense>
                }
              />
              <Route
                path="petugas"
                element={
                  <Suspense fallback={<LoadingSpinner label="Memuat monitoring petugas..." />}>
                    <PetugasMonitoringPage />
                  </Suspense>
                }
              />

              <Route element={<RequireAdmin />}>
                <Route
                  path="pengaturan"
                  element={
                    <Suspense fallback={<LoadingSpinner label="Memuat pengaturan DKM..." />}>
                      <PengaturanPage />
                    </Suspense>
                  }
                />
              </Route>
            </Route>
          </Route>

          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}

export default App;
