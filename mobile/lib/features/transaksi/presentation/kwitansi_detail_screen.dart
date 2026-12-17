import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/result/app_result.dart';
import '../../../data/models/transaksi.dart';
import '../../../data/providers.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import 'widgets/receipt_preview_card.dart';

final class KwitansiDetailScreen extends ConsumerStatefulWidget {
  const KwitansiDetailScreen({
    super.key,
    required this.transaksi,
    this.autoPrintOnOpen = false,
  });

  final Transaksi transaksi;
  final bool autoPrintOnOpen;

  @override
  ConsumerState<KwitansiDetailScreen> createState() => _KwitansiDetailScreenState();
}

final class _KwitansiDetailScreenState extends ConsumerState<KwitansiDetailScreen> {
  final _receiptBoundaryKey = GlobalKey();
  bool _printing = false;
  bool _sharing = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoPrintOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_triggerAutoPrintIfEnabled());
      });
    }
  }

  Future<void> _triggerAutoPrintIfEnabled() async {
    final settings = ref.read(printerRepositoryProvider).loadSettings();
    if (!settings.autoPrint || settings.macAddress == null) return;
    await _printReceipt();
  }

  Future<void> _printReceipt() async {
    setState(() {
      _printing = true;
      _statusMessage = null;
      _isError = false;
    });

    final result = await ref
        .read(printerRepositoryProvider)
        .printTransaksi(widget.transaksi);

    if (!mounted) return;
    setState(() {
      _printing = false;
      switch (result) {
        case AppSuccess<void>():
          _statusMessage = 'Struk berhasil dicetak ke printer thermal.';
          _isError = false;
        case AppError<void>(:final message):
          _statusMessage = message;
          _isError = true;
      }
    });
  }

  Future<void> _shareAsPng() async {
    setState(() {
      _sharing = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final renderObj = _receiptBoundaryKey.currentContext?.findRenderObject();
      if (renderObj is! RenderRepaintBoundary) {
        throw Exception('Pratinjau struk belum siap dirender.');
      }

      final image = await renderObj.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Gagal mengonversi struk ke PNG.');
      }

      final tempDir = await getTemporaryDirectory();
      final safeCode = widget.transaksi.kodeTransaksi.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file = File('${tempDir.path}/struk_$safeCode.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      await Share.shareXFiles(
        <XFile>[XFile(file.path)],
        text:
            'Tanda Terima ZISWAF Masjid Al Falah Sariasih — ${widget.transaksi.kodeTransaksi} (${widget.transaksi.namaMuzakkiPerwakilan})',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Gagal membagikan struk PNG: $e';
          _isError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.read(printerRepositoryProvider).loadSettings();

    return Scaffold(
      appBar: AppBar(
        title: Text('Kwitansi ${widget.transaksi.kodeTransaksi}'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Pengaturan Printer',
            onPressed: () {
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrinterSettingsScreen(),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.print_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (widget.transaksi.isOfflinePending) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.cloud_off_rounded, color: Color(0xFFB45309)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tersimpan di Antrean Offline dengan nomor sementara. Struk tetap dapat dicetak dan akan disinkronkan otomatis saat online.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (_statusMessage != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isError ? const Color(0xFFFFF1F2) : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isError ? const Color(0xFFFECDD3) : const Color(0xFFA7F3D0),
                ),
              ),
              child: Text(
                _statusMessage!,
                style: TextStyle(
                  fontSize: 13,
                  color: _isError ? const Color(0xFF9F1239) : const Color(0xFF065F46),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Pratinjau Struk (di-capture untuk Share PNG)
          RepaintBoundary(
            key: _receiptBoundaryKey,
            child: ReceiptPreviewCard(
              transaksi: widget.transaksi,
              paperWidthMm: settings.paperWidthMm,
            ),
          ),
          const SizedBox(height: 18),

          FilledButton.icon(
            onPressed: _printing ? null : _printReceipt,
            icon: _printing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.print_rounded),
            label: Text(_printing ? 'Mencetak...' : 'Cetak Ulang Struk Thermal'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _sharing ? null : _shareAsPng,
            icon: _sharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_rounded),
            label: Text(_sharing ? 'Menyiapkan Gambar...' : 'Bagikan Struk (PNG) ke WhatsApp'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kembali ke Dashboard'),
          ),
        ],
      ),
    );
  }
}
