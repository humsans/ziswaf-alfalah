import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'printer_settings_notifier.dart';

final class PrinterSettingsScreen extends ConsumerWidget {
  const PrinterSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(printerSettingsNotifierProvider);
    final notifier = ref.read(printerSettingsNotifierProvider.notifier);
    final settings = state.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Printer Thermal'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (state.errorMessage != null) ...<Widget>[
            _StatusBanner(
              text: state.errorMessage!,
              isError: true,
            ),
            const SizedBox(height: 12),
          ],
          if (state.statusMessage != null) ...<Widget>[
            _StatusBanner(
              text: state.statusMessage!,
              isError: false,
            ),
            const SizedBox(height: 12),
          ],

          // Kartu Printer Tersimpan
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.print_rounded,
                        color: state.isConnected
                            ? const Color(0xFF059669)
                            : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Printer Aktif',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(
                          state.isConnected ? 'Terhubung' : 'Belum Terhubung',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: state.isConnected
                                ? const Color(0xFF065F46)
                                : const Color(0xFF475569),
                          ),
                        ),
                        backgroundColor: state.isConnected
                            ? const Color(0xFFD1FAE5)
                            : const Color(0xFFF1F5F9),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    settings.deviceName ?? 'Belum ada printer dipilih',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (settings.macAddress != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      'MAC: ${settings.macAddress}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: state.isBusy ? null : notifier.testPrint,
                    icon: const Icon(Icons.receipt_long_rounded),
                    label: Text(state.isBusy ? 'Memproses...' : 'Tes Print Struk'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Pengaturan Ukuran Kertas & Auto-Print
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Ukuran Kertas Thermal',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sesuaikan dengan lebar rol kertas printer Bluetooth Anda.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(
                        value: 58,
                        label: Text('58mm (32 kolom)'),
                        icon: Icon(Icons.straighten_rounded),
                      ),
                      ButtonSegment<int>(
                        value: 80,
                        label: Text('80mm (48 kolom)'),
                        icon: Icon(Icons.straighten_rounded),
                      ),
                    ],
                    selected: <int>{settings.paperWidthMm},
                    onSelectionChanged: (values) {
                      if (values.isNotEmpty) {
                        unawaited(notifier.setPaperWidth(values.first));
                      }
                    },
                  ),
                  const Divider(height: 28),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Auto-Print Setelah Simpan',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Otomatis cetak struk kwitansi begitu transaksi ZISWAF tersimpan.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.autoPrint,
                    onChanged: (v) => unawaited(notifier.setAutoPrint(v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Scan Perangkat Bluetooth Classic
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Perangkat Bluetooth Ter-pair',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: state.isScanning ? null : notifier.scanPairedDevices,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                        ),
                        icon: state.isScanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.bluetooth_searching_rounded, size: 18),
                        label: Text(state.isScanning ? 'Memindai...' : 'Scan Printer'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (state.pairedDevices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Tekan "Scan Printer" untuk menampilkan printer thermal Bluetooth Classic yang sudah di-pair dengan HP ini.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    )
                  else
                    for (final device in state.pairedDevices)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.bluetooth_rounded, color: Color(0xFF059669)),
                        title: Text(
                          device.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(device.macAddress),
                        trailing: settings.macAddress == device.macAddress
                            ? const Chip(
                                label: Text('Dipilih'),
                                backgroundColor: Color(0xFFD1FAE5),
                                side: BorderSide.none,
                              )
                            : FilledButton(
                                onPressed: state.isBusy
                                    ? null
                                    : () => unawaited(notifier.connectDevice(device)),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(90, 36),
                                ),
                                child: const Text('Hubungkan'),
                              ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.text,
    required this.isError,
  });

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFF1F2) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? const Color(0xFFFECDD3) : const Color(0xFFA7F3D0),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: isError ? const Color(0xFF9F1239) : const Color(0xFF065F46),
        ),
      ),
    );
  }
}
