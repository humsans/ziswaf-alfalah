import '../formatters/rupiah_formatter.dart';

enum ReceiptLineAlign { left, center, right }

final class ReceiptLine {
  const ReceiptLine(
    this.text, {
    this.align = ReceiptLineAlign.left,
    this.bold = false,
    this.large = false,
  });

  final String text;
  final ReceiptLineAlign align;
  final bool bold;
  final bool large;
}

final class ReceiptPayload {
  const ReceiptPayload({
    required this.kodeTransaksi,
    required this.tanggalTransaksi,
    required this.tempatTinggal,
    required this.namaMuzakkiPerwakilan,
    required this.jumlahJiwaFitrah,
    required this.namaMuzakkiFitrah,
    required this.nominalFitrahUang,
    required this.beratFitrahBerasCentiKg,
    required this.nominalMaal,
    required this.nominalInfaq,
    required this.nominalWakaf,
    required this.jumlahHariFidyah,
    required this.namaMuzakkiFidyah,
    required this.nominalFidyah,
    required this.totalNominalUang,
    required this.metodePembayaran,
    required this.nominalTunai,
    required this.nominalTransfer,
    required this.namaPetugas,
    this.isOfflinePending = false,
  });

  final String kodeTransaksi;
  final DateTime tanggalTransaksi;
  final String tempatTinggal;
  final String namaMuzakkiPerwakilan;
  final int jumlahJiwaFitrah;
  final List<String> namaMuzakkiFitrah;
  final int nominalFitrahUang;
  final int beratFitrahBerasCentiKg;
  final int nominalMaal;
  final int nominalInfaq;
  final int nominalWakaf;
  final int jumlahHariFidyah;
  final List<String> namaMuzakkiFidyah;
  final int nominalFidyah;
  final int totalNominalUang;
  final String metodePembayaran;
  final int nominalTunai;
  final int nominalTransfer;
  final String namaPetugas;
  final bool isOfflinePending;
}

/// Dynamic Paper Width Engine untuk printer thermal 58mm (32 kolom) dan 80mm (48 kolom).
final class ReceiptFormatter {
  const ReceiptFormatter(this.maxCols) : assert(maxCols >= 24);

  factory ReceiptFormatter.fromPaperWidthMm(int paperWidthMm) {
    return ReceiptFormatter(paperWidthMm >= 80 ? 48 : 32);
  }

  final int maxCols;

  String separator([String ch = '-']) => ch * maxCols;

  String center(String text) {
    final trimmed = text.trim();
    if (trimmed.length >= maxCols) return trimmed.substring(0, maxCols);
    final padLeft = (maxCols - trimmed.length) ~/ 2;
    return '${' ' * padLeft}$trimmed';
  }

  /// Merender pasangan `label` (kiri) dan `value` (kanan) tanpa memotong nilai `Rp ...`.
  /// Jika gabungan lebih panjang dari `maxCols`, label dipindah ke baris atas dan nilai rata kanan.
  List<String> leftRight(String label, String value) {
    final cleanLabel = label.trim();
    final cleanValue = value.trim();
    if (cleanLabel.length + 1 + cleanValue.length <= maxCols) {
      final spaces = maxCols - cleanLabel.length - cleanValue.length;
      return <String>['$cleanLabel${' ' * spaces}$cleanValue'];
    }
    final wrappedLabel = _wrapText(cleanLabel);
    final padValue = cleanValue.length >= maxCols
        ? cleanValue
        : '${' ' * (maxCols - cleanValue.length)}$cleanValue';
    return <String>[...wrappedLabel, padValue];
  }

  List<String> _wrapText(String text) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const <String>[];
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      if (current.isEmpty) {
        current = word;
      } else if (current.length + 1 + word.length <= maxCols) {
        current = '$current $word';
      } else {
        lines.add(current);
        current = word;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  List<ReceiptLine> buildReceiptLines(ReceiptPayload p) {
    final lines = <ReceiptLine>[
      const ReceiptLine(
        'MASJID AL FALAH',
        align: ReceiptLineAlign.center,
        bold: true,
        large: true,
      ),
      const ReceiptLine(
        'SARIASIH - UNIT ZISWAF',
        align: ReceiptLineAlign.center,
        bold: true,
      ),
      const ReceiptLine(
        'Tanda Terima ZISWAF',
        align: ReceiptLineAlign.center,
      ),
      ReceiptLine(separator('=')),
    ];

    void addPair(String l, String r, {bool bold = false}) {
      for (final row in leftRight(l, r)) {
        lines.add(ReceiptLine(row, bold: bold));
      }
    }

    addPair('No. Kwitansi', p.kodeTransaksi, bold: true);
    if (p.isOfflinePending) {
      lines.add(
        const ReceiptLine(
          '[ANTRIAN OFFLINE - BELUM SINKRON]',
          align: ReceiptLineAlign.center,
          bold: true,
        ),
      );
    }
    addPair('Tanggal', RupiahFormatter.formatDateTimeWib(p.tanggalTransaksi));
    addPair('Wilayah', p.tempatTinggal);
    addPair('Muzakki', p.namaMuzakkiPerwakilan, bold: true);
    lines.add(ReceiptLine(separator('-')));

    if (p.nominalFitrahUang > 0 || p.beratFitrahBerasCentiKg > 0 || p.jumlahJiwaFitrah > 0) {
      lines.add(ReceiptLine('Zakat Fitrah (${p.jumlahJiwaFitrah} jiwa)', bold: true));
      if (p.namaMuzakkiFitrah.isNotEmpty) {
        for (final w in _wrapText('Nama: ${p.namaMuzakkiFitrah.join(', ')}')) {
          lines.add(ReceiptLine(w));
        }
      }
      if (p.nominalFitrahUang > 0) {
        addPair('  Uang Fitrah', RupiahFormatter.formatRupiah(p.nominalFitrahUang));
      }
      if (p.beratFitrahBerasCentiKg > 0) {
        addPair(
          '  Beras Fitrah',
          RupiahFormatter.formatCentiKgDisplay(p.beratFitrahBerasCentiKg),
        );
      }
    }

    if (p.nominalMaal > 0) {
      addPair('Zakat Maal', RupiahFormatter.formatRupiah(p.nominalMaal));
    }
    if (p.nominalInfaq > 0) {
      addPair('Infaq/Shadaqah', RupiahFormatter.formatRupiah(p.nominalInfaq));
    }
    if (p.nominalWakaf > 0) {
      addPair('Wakaf', RupiahFormatter.formatRupiah(p.nominalWakaf));
    }
    if (p.nominalFidyah > 0 || p.jumlahHariFidyah > 0) {
      addPair(
        'Fidyah (${p.jumlahHariFidyah} hari)',
        RupiahFormatter.formatRupiah(p.nominalFidyah),
      );
      if (p.namaMuzakkiFidyah.isNotEmpty) {
        for (final w in _wrapText('  Atas nama: ${p.namaMuzakkiFidyah.join(', ')}')) {
          lines.add(ReceiptLine(w));
        }
      }
    }

    lines.add(ReceiptLine(separator('-')));
    addPair('TOTAL UANG', RupiahFormatter.formatRupiah(p.totalNominalUang), bold: true);
    if (p.beratFitrahBerasCentiKg > 0) {
      addPair(
        'TOTAL BERAS',
        RupiahFormatter.formatCentiKgDisplay(p.beratFitrahBerasCentiKg),
        bold: true,
      );
    }

    addPair('Metode', p.metodePembayaran);
    if (p.nominalTunai > 0) {
      addPair('  Tunai', RupiahFormatter.formatRupiah(p.nominalTunai));
    }
    if (p.nominalTransfer > 0) {
      addPair('  Transfer', RupiahFormatter.formatRupiah(p.nominalTransfer));
    }

    lines.add(ReceiptLine(separator('-')));
    addPair('Petugas', p.namaPetugas);
    lines.add(ReceiptLine(separator('=')));
    lines.add(
      const ReceiptLine(
        'Jazakumullahu Khairan Katsiran',
        align: ReceiptLineAlign.center,
        bold: true,
      ),
    );
    lines.add(
      const ReceiptLine(
        'Semoga menjadi amal jariyah',
        align: ReceiptLineAlign.center,
      ),
    );
    return lines;
  }

  List<ReceiptLine> buildTestPrintLines(String printerName, int paperWidthMm) {
    return <ReceiptLine>[
      const ReceiptLine(
        'MASJID AL FALAH',
        align: ReceiptLineAlign.center,
        bold: true,
        large: true,
      ),
      const ReceiptLine(
        'TES CETAK PRINTER THERMAL',
        align: ReceiptLineAlign.center,
        bold: true,
      ),
      ReceiptLine(separator('=')),
      ...leftRight('Printer', printerName).map(ReceiptLine.new),
      ...leftRight('Kertas', '${paperWidthMm}mm ($maxCols kolom)').map(ReceiptLine.new),
      ...leftRight('Contoh Nominal', RupiahFormatter.formatRupiah(1545000))
          .map((t) => ReceiptLine(t, bold: true)),
      ReceiptLine(separator('=')),
      const ReceiptLine(
        'Koneksi Printer Berhasil!',
        align: ReceiptLineAlign.center,
        bold: true,
      ),
    ];
  }
}
