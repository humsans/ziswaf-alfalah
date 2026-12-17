import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/auth/presentation/auth_notifier.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'theme/app_theme.dart';

final class ZiswafApp extends ConsumerWidget {
  const ZiswafApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authNotifierProvider);

    return MaterialApp(
      title: 'ZISWAF Masjid Al Falah',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: authAsync.when(
        loading: () => const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Memuat sesi petugas...'),
              ],
            ),
          ),
        ),
        error: (_, __) => const LoginScreen(),
        data: (session) => session == null ? const LoginScreen() : const DashboardScreen(),
      ),
    );
  }
}
