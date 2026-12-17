import 'package:shared_preferences/shared_preferences.dart';

import '../../core/receipt/receipt_formatter.dart';
import '../../core/result/app_result.dart';
import '../../services/bluetooth_printer_service.dart';
import '../models/printer_settings.dart';
import '../models/transaksi.dart';

final class PrinterRepository {
  PrinterRepository({
    required SharedPreferences prefs,
    required BluetoothPrinterService bluetoothService,
  })  : _prefs = prefs,
        _bluetoothService = bluetoothService;

  static const String _keyPaperWidth = 'paper_width_mm';
  static const String _keyMacAddress = 'printer_mac_address';
  static const String _keyDeviceName = 'printer_device_name';
  static const String _keyAutoPrint = 'printer_auto_print';

  final SharedPreferences _prefs;
  final BluetoothPrinterService _bluetoothService;

  PrinterSettings loadSettings() {
    final width = _prefs.getInt(_keyPaperWidth) ?? 58;
    return PrinterSettings(
      macAddress: _prefs.getString(_keyMacAddress),
      deviceName: _prefs.getString(_keyDeviceName),
      paperWidthMm: width >= 80 ? 80 : 58,
      autoPrint: _prefs.getBool(_keyAutoPrint) ?? true,
    );
  }

  Future<PrinterSettings> savePaperWidth(int paperWidthMm) async {
    final normalized = paperWidthMm >= 80 ? 80 : 58;
    await _prefs.setInt(_keyPaperWidth, normalized);
    return loadSettings();
  }

  Future<PrinterSettings> saveAutoPrint(bool enabled) async {
    await _prefs.setBool(_keyAutoPrint, enabled);
    return loadSettings();
  }

  Future<PrinterSettings> saveSelectedDevice(BluetoothPrinterDevice device) async {
    await _prefs.setString(_keyMacAddress, device.macAddress);
    await _prefs.setString(_keyDeviceName, device.name);
    return loadSettings();
  }

  Future<AppResult<List<BluetoothPrinterDevice>>> scanPairedPrinters() async {
    final granted = await _bluetoothService.requestPermissions();
    if (!granted) {
      return const AppError<List<BluetoothPrinterDevice>>(
        'Izin Bluetooth (BLUETOOTH_SCAN & BLUETOOTH_CONNECT) ditolak.',
      );
    }

    final enabled = await _bluetoothService.isBluetoothEnabled();
    if (!enabled) {
      return const AppError<List<BluetoothPrinterDevice>>(
        'Bluetooth tidak aktif. Nyalakan Bluetooth di perangkat Android Anda.',
      );
    }

    try {
      final devices = await _bluetoothService.getPairedDevices();
      return AppSuccess<List<BluetoothPrinterDevice>>(devices);
    } catch (e) {
      return AppError<List<BluetoothPrinterDevice>>('Gagal memindai printer: $e');
    }
  }

  Future<AppResult<PrinterSettings>> connectAndSave(BluetoothPrinterDevice device) async {
    final granted = await _bluetoothService.requestPermissions();
    if (!granted) {
      return const AppError<PrinterSettings>('Izin Bluetooth belum diberikan.');
    }

    try {
      final connected = await _bluetoothService.connect(device.macAddress);
      if (!connected) {
        return AppError<PrinterSettings>(
          'Gagal menyambung ke ${device.name} (${device.macAddress}). Pastikan printer menyala.',
        );
      }
      final saved = await saveSelectedDevice(device);
      return AppSuccess<PrinterSettings>(saved);
    } catch (e) {
      return AppError<PrinterSettings>('Gagal menghubungkan printer: $e');
    }
  }

  Future<bool> isConnected() => _bluetoothService.isConnected();

  Future<AppResult<void>> _ensureConnected(PrinterSettings settings) async {
    final mac = settings.macAddress;
    if (mac == null || mac.isEmpty) {
      return const AppError<void>(
        'Belum ada printer yang dipilih. Buka Pengaturan Printer terlebih dahulu.',
      );
    }

    final already = await _bluetoothService.isConnected();
    if (already) return const AppSuccess<void>(null);

    final granted = await _bluetoothService.requestPermissions();
    if (!granted) {
      return const AppError<void>('Izin Bluetooth belum diaktifkan.');
    }

    final ok = await _bluetoothService.connect(mac);
    if (!ok) {
      return AppError<void>(
        'Tidak dapat tersambung ke printer ${settings.deviceName ?? mac}.',
      );
    }
    return const AppSuccess<void>(null);
  }

  Future<AppResult<void>> printTransaksi(Transaksi transaksi) async {
    final settings = loadSettings();
    final conn = await _ensureConnected(settings);
    if (conn is AppError<void>) return conn;

    try {
      final formatter = ReceiptFormatter.fromPaperWidthMm(settings.paperWidthMm);
      final lines = formatter.buildReceiptLines(transaksi.toReceiptPayload());
      final ok = await _bluetoothService.printLines(
        lines: lines,
        paperWidthMm: settings.paperWidthMm,
      );
      if (!ok) {
        return const AppError<void>('Gagal mengirim data ESC/POS ke printer thermal.');
      }
      return const AppSuccess<void>(null);
    } catch (e) {
      return AppError<void>('Terjadi kesalahan saat mencetak struk: $e');
    }
  }

  Future<AppResult<void>> testPrint() async {
    final settings = loadSettings();
    final conn = await _ensureConnected(settings);
    if (conn is AppError<void>) return conn;

    try {
      final formatter = ReceiptFormatter.fromPaperWidthMm(settings.paperWidthMm);
      final lines = formatter.buildTestPrintLines(
        settings.deviceName ?? 'Thermal Printer',
        settings.paperWidthMm,
      );
      final ok = await _bluetoothService.printLines(
        lines: lines,
        paperWidthMm: settings.paperWidthMm,
      );
      if (!ok) {
        return const AppError<void>('Tes cetak gagal dikirim ke printer.');
      }
      return const AppSuccess<void>(null);
    } catch (e) {
      return AppError<void>('Gagal tes print: $e');
    }
  }
}
