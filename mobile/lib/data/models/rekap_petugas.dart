import '../../core/formatters/rupiah_formatter.dart';

final class PetugasTodaySummary {
  const PetugasTodaySummary({
    required this.jumlahTransaksi,
    required this.totalNominalUang,
    required this.totalTunai,
    required this.totalTransfer,
    required this.totalBerasCentiKg,
    required this.offlinePendingCount,
  });

  static const PetugasTodaySummary empty = PetugasTodaySummary(
    jumlahTransaksi: 0,
    totalNominalUang: 0,
    totalTunai: 0,
    totalTransfer: 0,
    totalBerasCentiKg: 0,
    offlinePendingCount: 0,
  );

  final int jumlahTransaksi;
  final int totalNominalUang;
  final int totalTunai;
  final int totalTransfer;
  final int totalBerasCentiKg;
  final int offlinePendingCount;

  PetugasTodaySummary addOffline({
    required int count,
    required int uang,
    required int tunai,
    required int transfer,
    required int berasCentiKg,
  }) {
    return PetugasTodaySummary(
      jumlahTransaksi: jumlahTransaksi + count,
      totalNominalUang: totalNominalUang + uang,
      totalTunai: totalTunai + tunai,
      totalTransfer: totalTransfer + transfer,
      totalBerasCentiKg: totalBerasCentiKg + berasCentiKg,
      offlinePendingCount: count,
    );
  }

  factory PetugasTodaySummary.fromLeaderboardJson(Map<String, dynamic> json) {
    return PetugasTodaySummary(
      jumlahTransaksi: (json['jumlah_transaksi'] as num?)?.toInt() ?? 0,
      totalNominalUang: RupiahFormatter.parseRupiahString(json['total_nominal_uang']),
      totalTunai: RupiahFormatter.parseRupiahString(json['total_tunai']),
      totalTransfer: RupiahFormatter.parseRupiahString(json['total_transfer']),
      totalBerasCentiKg: RupiahFormatter.parseCentiKg(json['total_berat_beras_kg']),
      offlinePendingCount: 0,
    );
  }
}
