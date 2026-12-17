import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class ConnectivityService {
  Future<bool> isOnline();
  Stream<bool> watchOnlineStatus();
}

final class PlusConnectivityService implements ConnectivityService {
  PlusConnectivityService([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  Future<bool> isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _hasConnection(results);
  }

  @override
  Stream<bool> watchOnlineStatus() {
    return _connectivity.onConnectivityChanged.map(_hasConnection).distinct();
  }
}
