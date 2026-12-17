import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/formatters/rupiah_formatter.dart';
import '../../core/result/app_result.dart';
import '../../services/api_client.dart';
import '../../services/connectivity_service.dart';
import '../../services/local_queue_storage.dart';
import '../models/rekap_petugas.dart';
import '../models/transaksi.dart';
import '../models/user.dart';

final class OfflineSyncReport {
  const OfflineSyncReport({
    required this.syncedCount,
    required this.remainingCount,
    this.errorMessage,
  });

  final int syncedCount;
  final int remainingCount;
  final String? errorMessage;
}

final class TransaksiRepository {
  TransaksiRepository({
    required ApiClient apiClient,
    required OfflineQueueStore queueStore,
    required ConnectivityService connectivity,
    DateTime Function()? clock,
    Uuid? uuid,
  })  : _apiClient = apiClient,
        _queueStore = queueStore,
        _connectivity = connectivity,
        _clock = clock ?? DateTime.now,
        _uuid = uuid ?? const Uuid();

  final ApiClient _apiClient;
  final OfflineQueueStore _queueStore;
  final ConnectivityService _connectivity;
  final DateTime Function() _clock;
  final Uuid _uuid;

  List<PendingOfflineTransaksi> getPendingOfflineList() {
    final items = <PendingOfflineTransaksi>[];
    for (final raw in _queueStore.readAll()) {
      try {
        items.add(
          PendingOfflineTransaksi.fromStorageJson(
            jsonDecode(raw) as Map<String, dynamic>,
          ),
        );
      } catch (_) {
        // Lewati entry korup jika ada
      }
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  /// Menyimpan transaksi ke server; jika offline atau gagal jaringan, masuk antrean lokal
  /// dengan nomor sementara agar petugas tetap bisa mencetak struk.
  Future<AppResult<Transaksi>> submitTransaksi({
    required CreateTransaksiPayload payload,
    required AuthUser petugas,
  }) async {
    final online = await _connectivity.isOnline();
    if (!online) {
      final queued = await _enqueueOffline(payload: payload, petugas: petugas);
      return AppSuccess<Transaksi>(queued.toTransaksiPreview());
    }

    try {
      final serverTransaksi = await _sendToServer(payload, petugas.nama);
      return AppSuccess<Transaksi>(serverTransaksi);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        final queued = await _enqueueOffline(payload: payload, petugas: petugas);
        return AppSuccess<Transaksi>(queued.toTransaksiPreview());
      }
      return AppError<Transaksi>(e.message, statusCode: e.statusCode);
    } catch (_) {
      final queued = await _enqueueOffline(payload: payload, petugas: petugas);
      return AppSuccess<Transaksi>(queued.toTransaksiPreview());
    }
  }

  Future<PendingOfflineTransaksi> _enqueueOffline({
    required CreateTransaksiPayload payload,
    required AuthUser petugas,
  }) async {
    final now = _clock();
    final localId = _uuid.v4();
    final cleanWilayah = payload.tempatTinggal.replaceAll(' ', '');
    final wib = now.toUtc().add(const Duration(hours: 7));
    final stamp = '${wib.hour.toString().padLeft(2, '0')}'
        '${wib.minute.toString().padLeft(2, '0')}'
        '${wib.second.toString().padLeft(2, '0')}';
    final pending = PendingOfflineTransaksi(
      localId: localId,
      tempKodeTransaksi: 'OFF-$cleanWilayah-$stamp',
      createdAt: now,
      petugasId: petugas.id,
      namaPetugas: petugas.nama,
      payload: payload,
    );
    await _queueStore.put(localId, jsonEncode(pending.toStorageJson()));
    return pending;
  }

  Future<Transaksi> _sendToServer(
    CreateTransaksiPayload payload,
    String fallbackPetugasName,
  ) async {
    var finalPayload = payload;
    if (finalPayload.buktiBayarPath == null &&
        finalPayload.localBuktiImagePath != null &&
        finalPayload.localBuktiImagePath!.isNotEmpty) {
      final uploadedUrl = await _apiClient.uploadBuktiBayar(
        finalPayload.localBuktiImagePath!,
      );
      finalPayload = finalPayload.copyWith(buktiBayarPath: uploadedUrl);
    }

    final json = await _apiClient.postJson('/api/transaksi', finalPayload.toApiJson());
    return Transaksi.fromApiJson(json, fallbackPetugas: fallbackPetugasName);
  }

  /// Sinkronisasi seluruh transaksi tertunda di antrean lokal ke server.
  Future<OfflineSyncReport> syncPendingQueue() async {
    final pending = getPendingOfflineList();
    if (pending.isEmpty) {
      return const OfflineSyncReport(syncedCount: 0, remainingCount: 0);
    }

    final online = await _connectivity.isOnline();
    if (!online) {
      return OfflineSyncReport(
        syncedCount: 0,
        remainingCount: pending.length,
        errorMessage: 'Perangkat masih offline.',
      );
    }

    var synced = 0;
    String? lastError;
    for (final item in pending) {
      try {
        await _sendToServer(item.payload, item.namaPetugas);
        await _queueStore.delete(item.localId);
        synced++;
      } on ApiException catch (e) {
        lastError = e.message;
        if (e.isNetworkError) break;
      } catch (e) {
        lastError = e.toString();
        break;
      }
    }

    final remaining = getPendingOfflineList().length;
    return OfflineSyncReport(
      syncedCount: synced,
      remainingCount: remaining,
      errorMessage: lastError,
    );
  }

  Future<PetugasTodaySummary> fetchPetugasTodaySummary(AuthUser petugas) async {
    final todayYmd = RupiahFormatter.formatDateYmdWib(_clock());
    var serverSummary = PetugasTodaySummary.empty;

    try {
      final res = await _apiClient.getJson(
        '/api/rekap/petugas',
        query: <String, String>{
          'tanggal': todayYmd,
          'petugas_id': petugas.id,
        },
      );
      final leaderboard = res['leaderboard'];
      if (leaderboard is List && leaderboard.isNotEmpty) {
        final first = leaderboard.first;
        if (first is Map<String, dynamic>) {
          serverSummary = PetugasTodaySummary.fromLeaderboardJson(first);
        }
      }
    } catch (_) {
      // Jika offline, tetap tampilkan total dari antrean lokal hari ini
    }

    final offlineToday = getPendingOfflineList().where((item) {
      return item.petugasId == petugas.id &&
          RupiahFormatter.formatDateYmdWib(item.createdAt) == todayYmd;
    }).toList(growable: false);

    if (offlineToday.isEmpty) return serverSummary;

    var offUang = 0;
    var offTunai = 0;
    var offTransfer = 0;
    var offBeras = 0;
    for (final item in offlineToday) {
      offUang += item.payload.totalNominalUang;
      offTunai += item.payload.nominalTunai;
      offTransfer += item.payload.nominalTransfer;
      offBeras += item.payload.beratFitrahBerasCentiKg;
    }

    return serverSummary.addOffline(
      count: offlineToday.length,
      uang: offUang,
      tunai: offTunai,
      transfer: offTransfer,
      berasCentiKg: offBeras,
    );
  }

  Future<List<Transaksi>> fetchRecentTransaksi(AuthUser petugas) async {
    final todayYmd = RupiahFormatter.formatDateYmdWib(_clock());
    final pendingPreviews = getPendingOfflineList()
        .where((p) => p.petugasId == petugas.id)
        .toList()
        .reversed
        .map((p) => p.toTransaksiPreview())
        .toList(growable: false);

    try {
      final res = await _apiClient.getJson(
        '/api/transaksi',
        query: <String, String>{
          'tanggal': todayYmd,
          'petugas_id': petugas.id,
          'limit': '20',
          'page': '1',
        },
      );
      final rawList = res['data'];
      final serverList = rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map((m) => Transaksi.fromApiJson(m, fallbackPetugas: petugas.nama))
              .toList(growable: false)
          : const <Transaksi>[];
      return <Transaksi>[...pendingPreviews, ...serverList];
    } catch (_) {
      return pendingPreviews;
    }
  }
}
