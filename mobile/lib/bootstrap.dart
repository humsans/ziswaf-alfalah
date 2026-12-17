import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/providers.dart';
import 'services/local_queue_storage.dart';

/// Composition root: inisialisasi infrastruktur async sekali saat startup,
/// lalu override placeholder providers di ProviderScope.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  final offlineBox = await Hive.openBox<String>('ziswaf_offline_queue_v1');
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(prefs),
        offlineQueueStoreProvider.overrideWithValue(HiveOfflineQueueStore(offlineBox)),
      ],
      child: const ZiswafApp(),
    ),
  );
}
