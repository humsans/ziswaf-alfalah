final class BluetoothPrinterDevice {
  const BluetoothPrinterDevice({
    required this.name,
    required this.macAddress,
  });

  final String name;
  final String macAddress;
}

final class PrinterSettings {
  const PrinterSettings({
    this.macAddress,
    this.deviceName,
    this.paperWidthMm = 58,
    this.autoPrint = true,
  });

  final String? macAddress;
  final String? deviceName;
  final int paperWidthMm; // 58 (32 cols) atau 80 (48 cols)
  final bool autoPrint;

  int get maxCols => paperWidthMm >= 80 ? 48 : 32;

  PrinterSettings copyWith({
    String? macAddress,
    String? deviceName,
    int? paperWidthMm,
    bool? autoPrint,
    bool clearDevice = false,
  }) {
    return PrinterSettings(
      macAddress: clearDevice ? null : (macAddress ?? this.macAddress),
      deviceName: clearDevice ? null : (deviceName ?? this.deviceName),
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      autoPrint: autoPrint ?? this.autoPrint,
    );
  }
}
