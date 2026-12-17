import 'package:flutter_test/flutter_test.dart';
import 'package:ziswaf_alfalah_mobile/core/receipt/receipt_formatter.dart';

void main() {
  group('ReceiptFormatter', () {
    test('58mm menggunakan 32 kolom dan 80mm menggunakan 48 kolom', () {
      final f58 = ReceiptFormatter.fromPaperWidthMm(58);
      final f80 = ReceiptFormatter.fromPaperWidthMm(80);

      expect(f58.maxCols, 32);
      expect(f58.separator('-').length, 32);
      expect(f80.maxCols, 48);
      expect(f80.separator('-').length, 48);
    });

    test('leftRight menjaga nominal Rp rata kanan tanpa terpotong di 58mm', () {
      const formatter = ReceiptFormatter(32);
      final lines = formatter.leftRight('Zakat Maal', 'Rp 2.500.000');

      expect(lines.length, 1);
      expect(lines.first.length, 32);
      expect(lines.first.startsWith('Zakat Maal'), isTrue);
      expect(lines.first.endsWith('Rp 2.500.000'), isTrue);
    });

    test('leftRight memindahkan nominal ke baris baru jika label terlalu panjang', () {
      const formatter = ReceiptFormatter(32);
      final lines = formatter.leftRight(
        'Infaq Pembangunan Masjid Al Falah Sariasih',
        'Rp 15.000.000',
      );

      expect(lines.length, greaterThan(1));
      expect(lines.last.trim(), 'Rp 15.000.000');
      expect(lines.last.length, 32);
    });

    test('buildReceiptLines menyertakan semua kategori aktif dan tanda offline jika tertunda', () {
      final formatter = ReceiptFormatter.fromPaperWidthMm(58);
      final lines = formatter.buildReceiptLines(
        ReceiptPayload(
          kodeTransaksi: 'OFF-RT01-120000',
          tanggalTransaksi: DateTime.utc(2026, 3, 25, 5, 0),
          tempatTinggal: 'RT 01',
          namaMuzakkiPerwakilan: 'Ahmad Fauzi',
          jumlahJiwaFitrah: 4,
          namaMuzakkiFitrah: const <String>['Ahmad', 'Siti', 'Budi', 'Ani'],
          nominalFitrahUang: 160000,
          beratFitrahBerasCentiKg: 250,
          nominalMaal: 1000000,
          nominalInfaq: 50000,
          nominalWakaf: 200000,
          jumlahHariFidyah: 2,
          namaMuzakkiFidyah: const <String>['Kakek Ahmad'],
          nominalFidyah: 90000,
          totalNominalUang: 1500000,
          metodePembayaran: 'KOMBINASI',
          nominalTunai: 500000,
          nominalTransfer: 1000000,
          namaPetugas: 'Ust. Hendra',
          isOfflinePending: true,
        ),
      );

      final joined = lines.map((l) => l.text).join('\n');
      expect(joined, contains('MASJID AL FALAH'));
      expect(joined, contains('OFF-RT01-120000'));
      expect(joined, contains('ANTRIAN OFFLINE'));
      expect(joined, contains('Rp 1.500.000'));
      expect(joined, contains('2,5 kg'));
    });
  });
}
