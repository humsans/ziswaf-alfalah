import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_client.dart';
import '../services/bluetooth_printer_service.dart';
import '../services/connectivity_service.dart';
import '../services/local_queue_storage.dart';
import 'repositories/auth_repository.dart';
import 'repositories/printer_repository.dart';
import 'repositories/tarif_repository.dart';
import 'repositories/transaksi_repository.dart';

/// Placeholder providers — wajib di-override di `bootstrap.dart` dan di unit test.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider harus di-override di bootstrap()'),
);

final offlineQueueStoreProvider = Provider<OfflineQueueStore>(
  (ref) => throw UnimplementedError('offlineQueueStoreProvider harus di-override di bootstrap()'),
);

/// Service providers (keepAlive)
final apiClientProvider = Provider<ApiClient>((ref) => HttpApiClient());

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => PlusConnectivityService(),
);

final bluetoothPrinterServiceProvider = Provider<BluetoothPrinterService>(
  (ref) => ThermalBluetoothPrinterService(),
);

final onlineStatusStreamProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).watchOnlineStatus();
});

/// Repository providers (single source of truth)
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

final tarifRepositoryProvider = Provider<TarifRepository>((ref) {
  return TarifRepository(
    apiClient: ref.watch(apiClientProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

final transaksiRepositoryProvider = Provider<TransaksiRepository>((ref) {
  return TransaksiRepository(
    apiClient: ref.watch(apiClientProvider),
    queueStore: ref.watch(offlineQueueStoreProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final printerRepositoryProvider = Provider<PrinterRepository>((ref) {
  return PrinterRepository(
    prefs: ref.watch(sharedPreferencesProvider),
    bluetoothService: ref.watch(bluetoothPrinterServiceProvider),
  );
});
