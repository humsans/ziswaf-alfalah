import '../../core/formatters/rupiah_formatter.dart';

final class TarifAcuan {
  const TarifAcuan({
    required this.fitrahUangPerJiwa,
    required this.fitrahBerasPerJiwaCentiKg,
    required this.fidyahUangPerHari,
    this.updatedAt,
  });

  static const TarifAcuan defaults = TarifAcuan(
    fitrahUangPerJiwa: 40000,
    fitrahBerasPerJiwaCentiKg: 250,
    fidyahUangPerHari: 45000,
  );

  final int fitrahUangPerJiwa;
  final int fitrahBerasPerJiwaCentiKg;
  final int fidyahUangPerHari;
  final DateTime? updatedAt;

  factory TarifAcuan.fromJson(Map<String, dynamic> json) {
    return TarifAcuan(
      fitrahUangPerJiwa: RupiahFormatter.parseRupiahString(json['fitrah_uang_per_jiwa']),
      fitrahBerasPerJiwaCentiKg:
          RupiahFormatter.parseCentiKg(json['fitrah_beras_per_jiwa_kg']),
      fidyahUangPerHari: RupiahFormatter.parseRupiahString(json['fidyah_uang_per_hari']),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fitrah_uang_per_jiwa': fitrahUangPerJiwa.toString(),
        'fitrah_beras_per_jiwa_kg':
            RupiahFormatter.formatCentiKgApi(fitrahBerasPerJiwaCentiKg),
        'fidyah_uang_per_hari': fidyahUangPerHari.toString(),
        if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
      };
}
