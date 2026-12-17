import 'package:flutter_test/flutter_test.dart';
import 'package:ziswaf_alfalah_mobile/core/result/app_result.dart';
import 'package:ziswaf_alfalah_mobile/data/models/transaksi.dart';
import 'package:ziswaf_alfalah_mobile/data/models/user.dart';
import 'package:ziswaf_alfalah_mobile/data/repositories/transaksi_repository.dart';
import 'package:ziswaf_alfalah_mobile/services/api_client.dart';
import 'package:ziswaf_alfalah_mobile/services/connectivity_service.dart';
import 'package:ziswaf_alfalah_mobile/services/local_queue_storage.dart';

final class _FakeOfflineStore implements OfflineQueueStore {
  final Map<String, String> _data = <String, String>{};

  @override
  List<String> readAll() => _data.values.toList(growable: false);

  @override
  Future<void> put(String key, String jsonValue) async {
    _data[key] = jsonValue;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

final class _FakeConnectivity implements ConnectivityService {
  bool online = false;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> watchOnlineStatus() => Stream<bool>.value(online);
}

final class _FakeApiClient implements ApiClient {
  int postedCount = 0;

  @override
  void setToken(String? token) {}

  @override
  Future<Map<String, dynamic>> getJson(String path, {Map<String, String>? query}) async {
    return const <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) async {
    postedCount++;
    return <String, dynamic>{
      'id': 'srv-$postedCount',
      'kode_transaksi': '${body['tempat_tinggal']}-000$postedCount',
      'tanggal_transaksi': '2026-03-25T05:00:00Z',
      ...body,
    };
  }

  @override
  Future<String> uploadBuktiBayar(String localFilePath) async => '/uploads/fake.jpg';
}

void main() {
  test('simpan saat offline masuk antrean lokal lalu tersinkron saat online', () async {
    final store = _FakeOfflineStore();
    final connectivity = _FakeConnectivity()..online = false;
    final api = _FakeApiClient();

    final repo = TransaksiRepository(
      apiClient: api,
      queueStore: store,
      connectivity: connectivity,
      clock: () => DateTime.utc(2026, 3, 25, 5, 0),
    );

    const petugas = AuthUser(
      id: 'petugas-1',
      email: 'petugas@alfalah.local',
      nama: 'Ust. Hendra',
      role: 'PETUGAS',
      isActive: true,
    );

    const payload = CreateTransaksiPayload(
      tempatTinggal: 'RT 01',
      namaMuzakkiPerwakilan: 'Ahmad Fauzi',
      pilihanZiswaf: <String>['ZAKAT_FITRAH'],
      jumlahJiwaFitrah: 2,
      namaMuzakkiFitrah: <String>['Ahmad', 'Siti'],
      nominalFitrahUang: 80000,
      beratFitrahBerasCentiKg: 0,
      nominalMaal: 0,
      nominalInfaq: 0,
      nominalWakaf: 0,
      namaMuzakkiFidyah: <String>[],
      jumlahHariFidyah: 0,
      nominalFidyah: 0,
      metodePembayaran: 'TUNAI',
      nominalTunai: 80000,
      nominalTransfer: 0,
    );

    final submitRes = await repo.submitTransaksi(payload: payload, petugas: petugas);
    expect(submitRes, isA<AppSuccess<Transaksi>>());
    final offlinePreview = (submitRes as AppSuccess<Transaksi>).value;
    expect(offlinePreview.isOfflinePending, isTrue);
    expect(offlinePreview.kodeTransaksi, startsWith('OFF-RT01-'));
    expect(repo.getPendingOfflineList().length, 1);

    // Kembali online -> sinkronisasi otomatis ke server
    connectivity.online = true;
    final report = await repo.syncPendingQueue();
    expect(report.syncedCount, 1);
    expect(report.remainingCount, 0);
    expect(api.postedCount, 1);
  });
}
