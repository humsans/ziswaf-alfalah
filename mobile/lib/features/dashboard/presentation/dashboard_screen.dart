import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters/rupiah_formatter.dart';
import '../../../data/models/transaksi.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../transaksi/presentation/kwitansi_detail_screen.dart';
import '../../transaksi/presentation/transaksi_form_screen.dart';
import 'dashboard_notifier.dart';

final class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _openNewTransaksi(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TransaksiFormScreen()),
    );
    await ref.read(dashboardNotifierProvider.notifier).refresh();
  }

  Future<void> _openKwitansi(BuildContext context, Transaksi item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KwitansiDetailScreen(
          transaksi: item,
          autoPrintOnOpen: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authNotifierProvider).valueOrNull;
    final dashboardAsync = ref.watch(dashboardNotifierProvider);
    final notifier = ref.read(dashboardNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Posko ZISWAF Al Falah', style: TextStyle(fontSize: 17)),
            if (session != null)
              Text(
                '${session.user.nama} (${session.user.role})',
                style: const TextStyle(fontSize: 12, color: Color(0xFFD1FAE5)),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Pengaturan Printer Bluetooth',
            onPressed: () {
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrinterSettingsScreen(),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.print_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => unawaited(ref.read(authNotifierProvider.notifier).logout()),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: dashboardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Gagal memuat ringkasan: $err', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: notifier.refresh,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
          data: (data) {
            final s = data.summary;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                // Banner Antrean Offline
                if (s.offlinePendingCount > 0) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.cloud_upload_outlined, color: Color(0xFFB45309)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${s.offlinePendingCount} transaksi menunggu sinkronisasi ke server.',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: data.isSyncing ? null : notifier.syncOfflineQueue,
                          child: Text(data.isSyncing ? 'Sinkron...' : 'Sinkron'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                if (data.syncNotice != null) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Text(
                      data.syncNotice!,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF065F46)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Ringkasan Hari Ini Petugas
                const Text(
                  'Capaian Shift Anda Hari Ini',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFF059669), Color(0xFF0F766E)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Total Uang Tunai Hari Ini',
                        style: TextStyle(fontSize: 12, color: Color(0xFFD1FAE5)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        RupiahFormatter.formatRupiah(s.totalTunai),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Text(
                            'Transfer: ${RupiahFormatter.formatRupiah(s.totalTransfer)}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFFECFDF5)),
                          ),
                          const Spacer(),
                          Text(
                            'Total: ${RupiahFormatter.formatRupiah(s.totalNominalUang)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.receipt_long_rounded,
                        iconColor: const Color(0xFF0284C7),
                        label: 'Total Transaksi',
                        value: '${s.jumlahTransaksi} kwitansi',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.rice_bowl_rounded,
                        iconColor: const Color(0xFFD97706),
                        label: 'Beras Terkumpul',
                        value: RupiahFormatter.formatCentiKgDisplay(s.totalBerasCentiKg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Daftar Transaksi Hari Ini (untuk Cetak Ulang)
                const Text(
                  'Transaksi Hari Ini (Tap untuk Cetak Ulang)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (data.recentTransaksi.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Belum ada transaksi hari ini. Tekan tombol "+ Catat ZISWAF" di bawah untuk mulai mencatat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      ),
                    ),
                  )
                else
                  for (final item in data.recentTransaksi)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          onTap: () => unawaited(_openKwitansi(context, item)),
                          leading: CircleAvatar(
                            backgroundColor: item.isOfflinePending
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFD1FAE5),
                            child: Icon(
                              item.isOfflinePending
                                  ? Icons.cloud_off_rounded
                                  : Icons.check_circle_outline_rounded,
                              color: item.isOfflinePending
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF047857),
                            ),
                          ),
                          title: Text(
                            item.namaMuzakkiPerwakilan,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${item.kodeTransaksi} • ${item.tempatTinggal} • ${item.metodePembayaran}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                RupiahFormatter.formatRupiah(item.totalNominalUang),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              if (item.beratFitrahBerasCentiKg > 0)
                                Text(
                                  RupiahFormatter.formatCentiKgDisplay(
                                    item.beratFitrahBerasCentiKg,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(_openNewTransaksi(context, ref)),
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catat ZISWAF'),
      ),
    );
  }
}

final class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
