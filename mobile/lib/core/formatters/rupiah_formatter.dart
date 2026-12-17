/// Utilitas pemformatan nominal uang (integer rupiah) dan berat beras (centi-kg) tanpa floating-point drift.
abstract final class RupiahFormatter {
  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buf.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write('.');
      }
    }
    return isNegative ? '-Rp ${buf.toString()}' : 'Rp ${buf.toString()}';
  }

  /// Konversi string desimal dari API (mis. `"40000.00"` atau `"40000"`) ke integer rupiah presisi.
  static int parseRupiahString(Object? raw) {
    if (raw == null) return 0;
    if (raw is int) return raw;
    final s = raw.toString().trim();
    if (s.isEmpty) return 0;
    final dotIdx = s.indexOf('.');
    final whole = dotIdx == -1 ? s : s.substring(0, dotIdx);
    return int.tryParse(whole.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
  }

  /// Konversi string kg (mis. `"2.50"`, `"2,5"`, `"5"`) ke centi-kg integer (`250` = 2.50 kg).
  static int parseCentiKg(Object? raw) {
    if (raw == null) return 0;
    final s = raw.toString().trim().replaceAll(',', '.');
    if (s.isEmpty) return 0;
    final parts = s.split('.');
    final whole = int.tryParse(parts[0].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    var frac = 0;
    if (parts.length > 1) {
      final fracDigits = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
      if (fracDigits.length == 1) {
        frac = (int.tryParse(fracDigits) ?? 0) * 10;
      } else if (fracDigits.length >= 2) {
        frac = int.tryParse(fracDigits.substring(0, 2)) ?? 0;
      }
    }
    return whole * 100 + frac;
  }

  /// Format centi-kg untuk dikirim ke backend (`"2.50"`).
  static String formatCentiKgApi(int centiKg) {
    final safe = centiKg < 0 ? 0 : centiKg;
    final whole = safe ~/ 100;
    final frac = (safe % 100).toString().padLeft(2, '0');
    return '$whole.$frac';
  }

  /// Format centi-kg ramah tampilan (`"2,5 kg"` atau `"2,75 kg"` atau `"5 kg"`).
  static String formatCentiKgDisplay(int centiKg) {
    final safe = centiKg < 0 ? 0 : centiKg;
    final whole = safe ~/ 100;
    final frac = safe % 100;
    if (frac == 0) return '$whole kg';
    if (frac % 10 == 0) return '$whole,${frac ~/ 10} kg';
    return '$whole,${frac.toString().padLeft(2, '0')} kg';
  }

  static String formatDateTimeWib(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(wib.day)}/${p(wib.month)}/${wib.year} ${p(wib.hour)}:${p(wib.minute)} WIB';
  }

  static String formatDateYmdWib(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    String p(int n) => n.toString().padLeft(2, '0');
    return '${wib.year}-${p(wib.month)}-${p(wib.day)}';
  }
}
