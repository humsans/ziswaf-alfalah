import '../../core/formatters/rupiah_formatter.dart';
import '../../core/receipt/receipt_formatter.dart';

final class CreateTransaksiPayload {
  const CreateTransaksiPayload({
    required this.tempatTinggal,
    required this.namaMuzakkiPerwakilan,
    required this.pilihanZiswaf,
    required this.jumlahJiwaFitrah,
    required this.namaMuzakkiFitrah,
    required this.nominalFitrahUang,
    required this.beratFitrahBerasCentiKg,
    required this.nominalMaal,
    required this.nominalInfaq,
    required this.nominalWakaf,
    required this.namaMuzakkiFidyah,
    required this.jumlahHariFidyah,
    required this.nominalFidyah,
    required this.metodePembayaran,
    required this.nominalTunai,
    required this.nominalTransfer,
    this.buktiBayarPath,
    this.localBuktiImagePath,
  });

  final String tempatTinggal;
  final String namaMuzakkiPerwakilan;
  final List<String> pilihanZiswaf;
  final int jumlahJiwaFitrah;
  final List<String> namaMuzakkiFitrah;
  final int nominalFitrahUang;
  final int beratFitrahBerasCentiKg;
  final int nominalMaal;
  final int nominalInfaq;
  final int nominalWakaf;
  final List<String> namaMuzakkiFidyah;
  final int jumlahHariFidyah;
  final int nominalFidyah;
  final String metodePembayaran;
  final int nominalTunai;
  final int nominalTransfer;
  final String? buktiBayarPath;
  final String? localBuktiImagePath;

  int get totalNominalUang =>
      nominalFitrahUang + nominalMaal + nominalInfaq + nominalWakaf + nominalFidyah;

  CreateTransaksiPayload copyWith({
    String? buktiBayarPath,
    String? localBuktiImagePath,
  }) {
    return CreateTransaksiPayload(
      tempatTinggal: tempatTinggal,
      namaMuzakkiPerwakilan: namaMuzakkiPerwakilan,
      pilihanZiswaf: pilihanZiswaf,
      jumlahJiwaFitrah: jumlahJiwaFitrah,
      namaMuzakkiFitrah: namaMuzakkiFitrah,
      nominalFitrahUang: nominalFitrahUang,
      beratFitrahBerasCentiKg: beratFitrahBerasCentiKg,
      nominalMaal: nominalMaal,
      nominalInfaq: nominalInfaq,
      nominalWakaf: nominalWakaf,
      namaMuzakkiFidyah: namaMuzakkiFidyah,
      jumlahHariFidyah: jumlahHariFidyah,
      nominalFidyah: nominalFidyah,
      metodePembayaran: metodePembayaran,
      nominalTunai: nominalTunai,
      nominalTransfer: nominalTransfer,
      buktiBayarPath: buktiBayarPath ?? this.buktiBayarPath,
      localBuktiImagePath: localBuktiImagePath ?? this.localBuktiImagePath,
    );
  }

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'tempat_tinggal': tempatTinggal,
        'nama_muzakki_perwakilan': namaMuzakkiPerwakilan,
        'pilihan_ziswaf': pilihanZiswaf,
        'jumlah_jiwa_fitrah': jumlahJiwaFitrah,
        'nama_muzakki_fitrah': namaMuzakkiFitrah,
        'nominal_fitrah_uang': nominalFitrahUang.toString(),
        'berat_fitrah_beras_kg':
            RupiahFormatter.formatCentiKgApi(beratFitrahBerasCentiKg),
        'nominal_maal': nominalMaal.toString(),
        'nominal_infaq': nominalInfaq.toString(),
        'nominal_wakaf': nominalWakaf.toString(),
        'nama_muzakki_fidyah': namaMuzakkiFidyah,
        'jumlah_hari_fidyah': jumlahHariFidyah,
        'nominal_fidyah': nominalFidyah.toString(),
        'metode_pembayaran': metodePembayaran,
        'nominal_tunai': nominalTunai.toString(),
        'nominal_transfer': nominalTransfer.toString(),
        'bukti_bayar_path': buktiBayarPath,
      };

  Map<String, dynamic> toStorageJson() => <String, dynamic>{
        ...toApiJson(),
        'local_bukti_image_path': localBuktiImagePath,
      };

  factory CreateTransaksiPayload.fromStorageJson(Map<String, dynamic> json) {
    return CreateTransaksiPayload(
      tempatTinggal: (json['tempat_tinggal'] ?? 'UMUM').toString(),
      namaMuzakkiPerwakilan: (json['nama_muzakki_perwakilan'] ?? '').toString(),
      pilihanZiswaf: _stringList(json['pilihan_ziswaf']),
      jumlahJiwaFitrah: (json['jumlah_jiwa_fitrah'] as num?)?.toInt() ?? 0,
      namaMuzakkiFitrah: _stringList(json['nama_muzakki_fitrah']),
      nominalFitrahUang: RupiahFormatter.parseRupiahString(json['nominal_fitrah_uang']),
      beratFitrahBerasCentiKg:
          RupiahFormatter.parseCentiKg(json['berat_fitrah_beras_kg']),
      nominalMaal: RupiahFormatter.parseRupiahString(json['nominal_maal']),
      nominalInfaq: RupiahFormatter.parseRupiahString(json['nominal_infaq']),
      nominalWakaf: RupiahFormatter.parseRupiahString(json['nominal_wakaf']),
      namaMuzakkiFidyah: _stringList(json['nama_muzakki_fidyah']),
      jumlahHariFidyah: (json['jumlah_hari_fidyah'] as num?)?.toInt() ?? 0,
      nominalFidyah: RupiahFormatter.parseRupiahString(json['nominal_fidyah']),
      metodePembayaran: (json['metode_pembayaran'] ?? 'TUNAI').toString(),
      nominalTunai: RupiahFormatter.parseRupiahString(json['nominal_tunai']),
      nominalTransfer: RupiahFormatter.parseRupiahString(json['nominal_transfer']),
      buktiBayarPath: json['bukti_bayar_path'] as String?,
      localBuktiImagePath: json['local_bukti_image_path'] as String?,
    );
  }
}

final class Transaksi {
  const Transaksi({
    required this.id,
    required this.kodeTransaksi,
    required this.tanggalTransaksi,
    required this.tempatTinggal,
    required this.namaMuzakkiPerwakilan,
    required this.pilihanZiswaf,
    required this.jumlahJiwaFitrah,
    required this.namaMuzakkiFitrah,
    required this.nominalFitrahUang,
    required this.beratFitrahBerasCentiKg,
    required this.nominalMaal,
    required this.nominalInfaq,
    required this.nominalWakaf,
    required this.namaMuzakkiFidyah,
    required this.jumlahHariFidyah,
    required this.nominalFidyah,
    required this.totalNominalUang,
    required this.metodePembayaran,
    required this.nominalTunai,
    required this.nominalTransfer,
    required this.namaPetugas,
    this.buktiBayarPath,
    this.isOfflinePending = false,
  });

  final String id;
  final String kodeTransaksi;
  final DateTime tanggalTransaksi;
  final String tempatTinggal;
  final String namaMuzakkiPerwakilan;
  final List<String> pilihanZiswaf;
  final int jumlahJiwaFitrah;
  final List<String> namaMuzakkiFitrah;
  final int nominalFitrahUang;
  final int beratFitrahBerasCentiKg;
  final int nominalMaal;
  final int nominalInfaq;
  final int nominalWakaf;
  final List<String> namaMuzakkiFidyah;
  final int jumlahHariFidyah;
  final int nominalFidyah;
  final int totalNominalUang;
  final String metodePembayaran;
  final int nominalTunai;
  final int nominalTransfer;
  final String namaPetugas;
  final String? buktiBayarPath;
  final bool isOfflinePending;

  ReceiptPayload toReceiptPayload() {
    return ReceiptPayload(
      kodeTransaksi: kodeTransaksi,
      tanggalTransaksi: tanggalTransaksi,
      tempatTinggal: tempatTinggal,
      namaMuzakkiPerwakilan: namaMuzakkiPerwakilan,
      jumlahJiwaFitrah: jumlahJiwaFitrah,
      namaMuzakkiFitrah: namaMuzakkiFitrah,
      nominalFitrahUang: nominalFitrahUang,
      beratFitrahBerasCentiKg: beratFitrahBerasCentiKg,
      nominalMaal: nominalMaal,
      nominalInfaq: nominalInfaq,
      nominalWakaf: nominalWakaf,
      jumlahHariFidyah: jumlahHariFidyah,
      namaMuzakkiFidyah: namaMuzakkiFidyah,
      nominalFidyah: nominalFidyah,
      totalNominalUang: totalNominalUang,
      metodePembayaran: metodePembayaran,
      nominalTunai: nominalTunai,
      nominalTransfer: nominalTransfer,
      namaPetugas: namaPetugas,
      isOfflinePending: isOfflinePending,
    );
  }

  factory Transaksi.fromApiJson(Map<String, dynamic> json, {String fallbackPetugas = ''}) {
    return Transaksi(
      id: (json['id'] ?? '').toString(),
      kodeTransaksi: (json['kode_transaksi'] ?? '').toString(),
      tanggalTransaksi:
          DateTime.tryParse((json['tanggal_transaksi'] ?? '').toString()) ?? DateTime.now(),
      tempatTinggal: (json['tempat_tinggal'] ?? '').toString(),
      namaMuzakkiPerwakilan: (json['nama_muzakki_perwakilan'] ?? '').toString(),
      pilihanZiswaf: _stringList(json['pilihan_ziswaf']),
      jumlahJiwaFitrah: (json['jumlah_jiwa_fitrah'] as num?)?.toInt() ?? 0,
      namaMuzakkiFitrah: _stringList(json['nama_muzakki_fitrah']),
      nominalFitrahUang: RupiahFormatter.parseRupiahString(json['nominal_fitrah_uang']),
      beratFitrahBerasCentiKg:
          RupiahFormatter.parseCentiKg(json['berat_fitrah_beras_kg']),
      nominalMaal: RupiahFormatter.parseRupiahString(json['nominal_maal']),
      nominalInfaq: RupiahFormatter.parseRupiahString(json['nominal_infaq']),
      nominalWakaf: RupiahFormatter.parseRupiahString(json['nominal_wakaf']),
      namaMuzakkiFidyah: _stringList(json['nama_muzakki_fidyah']),
      jumlahHariFidyah: (json['jumlah_hari_fidyah'] as num?)?.toInt() ?? 0,
      nominalFidyah: RupiahFormatter.parseRupiahString(json['nominal_fidyah']),
      totalNominalUang: RupiahFormatter.parseRupiahString(json['total_nominal_uang']),
      metodePembayaran: (json['metode_pembayaran'] ?? 'TUNAI').toString(),
      nominalTunai: RupiahFormatter.parseRupiahString(json['nominal_tunai']),
      nominalTransfer: RupiahFormatter.parseRupiahString(json['nominal_transfer']),
      namaPetugas: (json['nama_petugas'] as String?)?.isNotEmpty == true
          ? json['nama_petugas'] as String
          : fallbackPetugas,
      buktiBayarPath: json['bukti_bayar_path'] as String?,
      isOfflinePending: false,
    );
  }
}

final class PendingOfflineTransaksi {
  const PendingOfflineTransaksi({
    required this.localId,
    required this.tempKodeTransaksi,
    required this.createdAt,
    required this.petugasId,
    required this.namaPetugas,
    required this.payload,
  });

  final String localId;
  final String tempKodeTransaksi;
  final DateTime createdAt;
  final String petugasId;
  final String namaPetugas;
  final CreateTransaksiPayload payload;

  Transaksi toTransaksiPreview() {
    return Transaksi(
      id: localId,
      kodeTransaksi: tempKodeTransaksi,
      tanggalTransaksi: createdAt,
      tempatTinggal: payload.tempatTinggal,
      namaMuzakkiPerwakilan: payload.namaMuzakkiPerwakilan,
      pilihanZiswaf: payload.pilihanZiswaf,
      jumlahJiwaFitrah: payload.jumlahJiwaFitrah,
      namaMuzakkiFitrah: payload.namaMuzakkiFitrah,
      nominalFitrahUang: payload.nominalFitrahUang,
      beratFitrahBerasCentiKg: payload.beratFitrahBerasCentiKg,
      nominalMaal: payload.nominalMaal,
      nominalInfaq: payload.nominalInfaq,
      nominalWakaf: payload.nominalWakaf,
      namaMuzakkiFidyah: payload.namaMuzakkiFidyah,
      jumlahHariFidyah: payload.jumlahHariFidyah,
      nominalFidyah: payload.nominalFidyah,
      totalNominalUang: payload.totalNominalUang,
      metodePembayaran: payload.metodePembayaran,
      nominalTunai: payload.nominalTunai,
      nominalTransfer: payload.nominalTransfer,
      namaPetugas: namaPetugas,
      buktiBayarPath: payload.buktiBayarPath ?? payload.localBuktiImagePath,
      isOfflinePending: true,
    );
  }

  Map<String, dynamic> toStorageJson() => <String, dynamic>{
        'local_id': localId,
        'temp_kode_transaksi': tempKodeTransaksi,
        'created_at': createdAt.toUtc().toIso8601String(),
        'petugas_id': petugasId,
        'nama_petugas': namaPetugas,
        'payload': payload.toStorageJson(),
      };

  factory PendingOfflineTransaksi.fromStorageJson(Map<String, dynamic> json) {
    return PendingOfflineTransaksi(
      localId: (json['local_id'] ?? '').toString(),
      tempKodeTransaksi: (json['temp_kode_transaksi'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
      petugasId: (json['petugas_id'] ?? '').toString(),
      namaPetugas: (json['nama_petugas'] ?? '').toString(),
      payload: CreateTransaksiPayload.fromStorageJson(
        json['payload'] as Map<String, dynamic>,
      ),
    );
  }
}

List<String> _stringList(Object? raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).toList(growable: false);
  }
  return const <String>[];
}
