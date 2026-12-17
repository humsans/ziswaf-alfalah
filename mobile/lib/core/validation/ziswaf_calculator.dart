/// Aturan bisnis ZISWAF Masjid Al Falah Sariasih (murni Dart, tanpa float untuk uang).
abstract final class ZiswafConstants {
  static const List<String> wilayahList = <String>[
    'RT 01',
    'RT 02',
    'RT 03',
    'RT 04',
    'RT 05',
    'RT 06',
    'RT 07',
    'RT 08',
    'RT 09',
    'RT 10',
    'RT 11',
    'RT 12',
    'UMUM',
  ];

  static const String kategoriFitrah = 'ZAKAT_FITRAH';
  static const String kategoriMaal = 'ZAKAT_MAAL';
  static const String kategoriInfaq = 'INFAQ';
  static const String kategoriWakaf = 'WAKAF';
  static const String kategoriFidyah = 'FIDYAH';

  static const String metodeTunai = 'TUNAI';
  static const String metodeTransfer = 'TRANSFER';
  static const String metodeKombinasi = 'KOMBINASI';
}

final class ZiswafInputSnapshot {
  const ZiswafInputSnapshot({
    required this.tempatTinggal,
    required this.namaMuzakkiPerwakilan,
    required this.nominalFitrahUang,
    required this.beratFitrahBerasCentiKg,
    required this.nominalMaal,
    required this.nominalInfaq,
    required this.nominalWakaf,
    required this.nominalFidyah,
    required this.metodePembayaran,
    required this.nominalTunai,
    required this.nominalTransfer,
  });

  final String tempatTinggal;
  final String namaMuzakkiPerwakilan;
  final int nominalFitrahUang;
  final int beratFitrahBerasCentiKg;
  final int nominalMaal;
  final int nominalInfaq;
  final int nominalWakaf;
  final int nominalFidyah;
  final String metodePembayaran;
  final int nominalTunai;
  final int nominalTransfer;
}

abstract final class ZiswafCalculator {
  static int calculateTotalUang(ZiswafInputSnapshot input) {
    return input.nominalFitrahUang +
        input.nominalMaal +
        input.nominalInfaq +
        input.nominalWakaf +
        input.nominalFidyah;
  }

  /// Auto-hitung nominal fitrah uang dari `jumlahJiwa * tarifPerJiwa`.
  static int autoFitrahUang(int jumlahJiwa, int tarifFitrahUangPerJiwa) {
    if (jumlahJiwa <= 0 || tarifFitrahUangPerJiwa <= 0) return 0;
    return jumlahJiwa * tarifFitrahUangPerJiwa;
  }

  /// Auto-hitung berat fitrah beras dalam centi-kg dari `jumlahJiwa * tarifCentiKgPerJiwa`.
  static int autoFitrahBerasCentiKg(int jumlahJiwa, int tarifFitrahBerasCentiKgPerJiwa) {
    if (jumlahJiwa <= 0 || tarifFitrahBerasCentiKgPerJiwa <= 0) return 0;
    return jumlahJiwa * tarifFitrahBerasCentiKgPerJiwa;
  }

  /// Auto-hitung nominal fidyah dari `jumlahHari * tarifFidyahPerHari`.
  static int autoFidyahUang(int jumlahHari, int tarifFidyahPerHari) {
    if (jumlahHari <= 0 || tarifFidyahPerHari <= 0) return 0;
    return jumlahHari * tarifFidyahPerHari;
  }

  /// Validasi aturan bisnis ZISWAF. Mengembalikan `null` jika valid, atau pesan error.
  static String? validate(ZiswafInputSnapshot input) {
    if (!ZiswafConstants.wilayahList.contains(input.tempatTinggal)) {
      return 'Pilih wilayah RT 01–RT 12 atau UMUM.';
    }
    if (input.namaMuzakkiPerwakilan.trim().isEmpty) {
      return 'Nama muzakki perwakilan wajib diisi.';
    }
    if (input.nominalFitrahUang < 0 ||
        input.beratFitrahBerasCentiKg < 0 ||
        input.nominalMaal < 0 ||
        input.nominalInfaq < 0 ||
        input.nominalWakaf < 0 ||
        input.nominalFidyah < 0 ||
        input.nominalTunai < 0 ||
        input.nominalTransfer < 0) {
      return 'Nominal atau berat beras tidak boleh bernilai negatif.';
    }

    final totalUang = calculateTotalUang(input);
    if (totalUang == 0 && input.beratFitrahBerasCentiKg == 0) {
      return 'Minimal harus ada nominal uang atau berat beras zakat.';
    }

    if (input.nominalTunai + input.nominalTransfer != totalUang) {
      return 'Jumlah Tunai + Transfer harus sama persis dengan Total Uang.';
    }

    if (totalUang > 0) {
      switch (input.metodePembayaran) {
        case ZiswafConstants.metodeTunai:
          if (input.nominalTransfer != 0 || input.nominalTunai != totalUang) {
            return 'Metode TUNAI mengharuskan nominal transfer 0.';
          }
        case ZiswafConstants.metodeTransfer:
          if (input.nominalTunai != 0 || input.nominalTransfer != totalUang) {
            return 'Metode TRANSFER mengharuskan nominal tunai 0.';
          }
        case ZiswafConstants.metodeKombinasi:
          if (input.nominalTunai <= 0 || input.nominalTransfer <= 0) {
            return 'Metode KOMBINASI mengharuskan nominal tunai dan transfer lebih dari 0.';
          }
        default:
          return 'Metode pembayaran tidak valid.';
      }
    }

    return null;
  }
}
