import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../core/receipt/receipt_formatter.dart';
import '../data/models/printer_settings.dart';

abstract interface class BluetoothPrinterService {
  Future<bool> requestPermissions();
  Future<bool> isBluetoothEnabled();
  Future<List<BluetoothPrinterDevice>> getPairedDevices();
  Future<bool> isConnected();
  Future<bool> connect(String macAddress);
  Future<bool> disconnect();
  Future<bool> printLines({
    required List<ReceiptLine> lines,
    required int paperWidthMm,
  });
}

final class ThermalBluetoothPrinterService implements BluetoothPrinterService {
  @override
  Future<bool> requestPermissions() async {
    final statuses = await <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? false;
    final connectOk = statuses[Permission.bluetoothConnect]?.isGranted ?? false;
    if (scanOk && connectOk) return true;

    // Fallback untuk Android <= 11 yang memeriksa izin melalui plugin
    return PrintBluetoothThermal.isPermissionBluetoothGranted;
  }

  @override
  Future<bool> isBluetoothEnabled() => PrintBluetoothThermal.bluetoothEnabled;

  @override
  Future<List<BluetoothPrinterDevice>> getPairedDevices() async {
    final devices = await PrintBluetoothThermal.pairedBluetooths;
    return devices
        .map(
          (d) => BluetoothPrinterDevice(
            name: d.name.isEmpty ? 'Printer Tanpa Nama' : d.name,
            macAddress: d.macAdress,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<bool> isConnected() => PrintBluetoothThermal.connectionStatus;

  @override
  Future<bool> connect(String macAddress) {
    return PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
  }

  @override
  Future<bool> disconnect() => PrintBluetoothThermal.disconnect;

  @override
  Future<bool> printLines({
    required List<ReceiptLine> lines,
    required int paperWidthMm,
  }) async {
    final profile = await CapabilityProfile.load();
    final paperSize = paperWidthMm >= 80 ? PaperSize.mm80 : PaperSize.mm58;
    final generator = Generator(paperSize, profile);

    final bytes = <int>[];
    bytes.addAll(generator.reset());

    for (final line in lines) {
      final posAlign = switch (line.align) {
        ReceiptLineAlign.left => PosAlign.left,
        ReceiptLineAlign.center => PosAlign.center,
        ReceiptLineAlign.right => PosAlign.right,
      };
      bytes.addAll(
        generator.text(
          line.text,
          styles: PosStyles(
            align: posAlign,
            bold: line.bold,
            height: line.large ? PosTextSize.size2 : PosTextSize.size1,
            width: line.large ? PosTextSize.size2 : PosTextSize.size1,
          ),
        ),
      );
    }

    bytes.addAll(generator.feed(3));
    bytes.addAll(generator.cut());

    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
