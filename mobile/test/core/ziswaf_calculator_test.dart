import 'package:flutter_test/flutter_test.dart';
import 'package:ziswaf_alfalah_mobile/core/validation/ziswaf_calculator.dart';

void main() {
  group('ZiswafCalculator', () {
    test('auto-hitung fitrah uang, fitrah beras, dan fidyah', () {
      expect(ZiswafCalculator.autoFitrahUang(4, 40000), 160000);
      expect(ZiswafCalculator.autoFitrahBerasCentiKg(3, 250), 750);
      expect(ZiswafCalculator.autoFidyahUang(5, 45000), 225000);
    });

    test('validasi sukses untuk KOMBINASI 5 kategori', () {
      const input = ZiswafInputSnapshot(
        tempatTinggal: 'RT 05',
        namaMuzakkiPerwakilan: 'Budi Santoso',
        nominalFitrahUang: 160000,
        beratFitrahBerasCentiKg: 250,
        nominalMaal: 500000,
        nominalInfaq: 40000,
        nominalWakaf: 200000,
        nominalFidyah: 100000,
        metodePembayaran: ZiswafConstants.metodeKombinasi,
        nominalTunai: 400000,
        nominalTransfer: 600000,
      );

      expect(ZiswafCalculator.calculateTotalUang(input), 1000000);
      expect(ZiswafCalculator.validate(input), isNull);
    });

    test('validasi gagal jika tunai + transfer tidak sama dengan total uang', () {
      const input = ZiswafInputSnapshot(
        tempatTinggal: 'RT 01',
        namaMuzakkiPerwakilan: 'Budi',
        nominalFitrahUang: 80000,
        beratFitrahBerasCentiKg: 0,
        nominalMaal: 0,
        nominalInfaq: 20000,
        nominalWakaf: 0,
        nominalFidyah: 0,
        metodePembayaran: ZiswafConstants.metodeKombinasi,
        nominalTunai: 50000,
        nominalTransfer: 40000,
      );

      expect(ZiswafCalculator.validate(input), isNotNull);
    });

    test('validasi sukses untuk zakat fitrah beras murni tanpa uang', () {
      const input = ZiswafInputSnapshot(
        tempatTinggal: 'UMUM',
        namaMuzakkiPerwakilan: 'Siti Rahma',
        nominalFitrahUang: 0,
        beratFitrahBerasCentiKg: 500,
        nominalMaal: 0,
        nominalInfaq: 0,
        nominalWakaf: 0,
        nominalFidyah: 0,
        metodePembayaran: ZiswafConstants.metodeTunai,
        nominalTunai: 0,
        nominalTransfer: 0,
      );

      expect(ZiswafCalculator.validate(input), isNull);
    });
  });
}
