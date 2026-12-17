import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/rekap_petugas.dart';
import '../../../data/models/transaksi.dart';
import '../../../data/models/user.dart';
import '../../../data/providers.dart';
import '../../auth/presentation/auth_notifier.dart';

final class DashboardState {
  const DashboardState({
    required this.summary,
    required this.recentTransaksi,
    this.isSyncing = false,
    this.syncNotice,
  });

  final PetugasTodaySummary summary;
  final List<Transaksi> recentTransaksi;
  final bool isSyncing;
  final String? syncNotice;

  DashboardState copyWith({
    PetugasTodaySummary? summary,
    List<Transaksi>? recentTransaksi,
    bool? isSyncing,
    String? syncNotice,
    bool clearNotice = false,
  }) {
    return DashboardState(
      summary: summary ?? this.summary,
      recentTransaksi: recentTransaksi ?? this.recentTransaksi,
      isSyncing: isSyncing ?? this.isSyncing,
      syncNotice: clearNotice ? null : (syncNotice ?? this.syncNotice),
    );
  }
}

final class DashboardNotifier extends AsyncNotifier<DashboardState> {
  @override
  Future<DashboardState> build() async {
    final session = await ref.watch(authNotifierProvider.future);
    if (session == null) {
      return const DashboardState(
        summary: PetugasTodaySummary.empty,
        recentTransaksi: <Transaksi>[],
      );
    }

    // Sinkronisasi otomatis antrean offline ketika jaringan kembali online
    ref.listen<AsyncValue<bool>>(onlineStatusStreamProvider, (_, next) {
      final online = next.valueOrNull ?? false;
      if (online) {
        final pending = ref.read(transaksiRepositoryProvider).getPendingOfflineList();
        if (pending.isNotEmpty) {
          unawaited(Future<void>.microtask(syncOfflineQueue));
        }
      }
    });

    return _fetchDashboard(session.user);
  }

  Future<DashboardState> _fetchDashboard(AuthUser user) async {
    final repo = ref.read(transaksiRepositoryProvider);
    final results = await Future.wait<Object>(<Future<Object>>[
      repo.fetchPetugasTodaySummary(user),
      repo.fetchRecentTransaksi(user),
    ]);
    return DashboardState(
      summary: results[0] as PetugasTodaySummary,
      recentTransaksi: results[1] as List<Transaksi>,
    );
  }

  Future<void> refresh() async {
    final session = ref.read(authNotifierProvider).valueOrNull;
    if (session == null) return;
    final currentNotice = state.valueOrNull?.syncNotice;
    final next = await _fetchDashboard(session.user);
    state = AsyncData<DashboardState>(next.copyWith(syncNotice: currentNotice));
  }

  Future<void> syncOfflineQueue() async {
    final session = ref.read(authNotifierProvider).valueOrNull;
    if (session == null) return;

    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData<DashboardState>(current.copyWith(isSyncing: true, clearNotice: true));
    }

    final report = await ref.read(transaksiRepositoryProvider).syncPendingQueue();
    final fresh = await _fetchDashboard(session.user);

    String? notice;
    if (report.syncedCount > 0 && report.remainingCount == 0) {
      notice = '${report.syncedCount} transaksi offline berhasil disinkronkan ke server.';
    } else if (report.syncedCount > 0) {
      notice =
          '${report.syncedCount} transaksi tersinkron, ${report.remainingCount} masih menunggu jaringan.';
    } else if (report.errorMessage != null) {
      notice = report.errorMessage;
    }

    state = AsyncData<DashboardState>(
      fresh.copyWith(isSyncing: false, syncNotice: notice),
    );
  }
}

final dashboardNotifierProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardState>(
  DashboardNotifier.new,
);
