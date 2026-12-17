import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result/app_result.dart';
import '../../../core/validation/ziswaf_calculator.dart';
import '../../../data/models/tarif_acuan.dart';
import '../../../data/models/transaksi.dart';
import '../../../data/models/user.dart';
import '../../../data/providers.dart';

final class TransaksiFormState {
  const TransaksiFormState({
    required this.tarif,
    this.tempatTinggal = 'RT 01',
    this.namaMuzakkiPerwakilan = '',
    this.selectedKategori = const <String>{ZiswafConstants.kategoriFitrah},
    this.jumlahJiwaFitrah = 1,
    this.namaMuzakkiFitrah = const <String>[],
    this.bayarFitrahUang = true,
    this.bayarFitrahBeras = false,
    this.nominalFitrahUang = 40000,
    this.beratFitrahBerasCentiKg = 0,
    this.nominalMaal = 0,
    this.nominalInfaq = 0,
    this.nominalWakaf = 0,
    this.jumlahHariFidyah = 0,
    this.namaMuzakkiFidyah = const <String>[],
    this.nominalFidyah = 0,
    this.metodePembayaran = ZiswafConstants.metodeTunai,
    this.nominalTunai = 40000,
    this.nominalTransfer = 0,
    this.localBuktiImagePath,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final TarifAcuan tarif;
  final String tempatTinggal;
  final String namaMuzakkiPerwakilan;
  final Set<String> selectedKategori;

  final int jumlahJiwaFitrah;
  final List<String> namaMuzakkiFitrah;
  final bool bayarFitrahUang;
  final bool bayarFitrahBeras;
  final int nominalFitrahUang;
  final int beratFitrahBerasCentiKg;

  final int nominalMaal;
  final int nominalInfaq;
  final int nominalWakaf;

  final int jumlahHariFidyah;
  final List<String> namaMuzakkiFidyah;
  final int nominalFidyah;

  final String metodePembayaran;
  final int nominalTunai;
  final int nominalTransfer;
  final String? localBuktiImagePath;

  final bool isSubmitting;
  final String? errorMessage;

  bool hasKategori(String k) => selectedKategori.contains(k);

  int get effectiveFitrahUang =>
      hasKategori(ZiswafConstants.kategoriFitrah) && bayarFitrahUang ? nominalFitrahUang : 0;

  int get effectiveFitrahBerasCentiKg =>
      hasKategori(ZiswafConstants.kategoriFitrah) && bayarFitrahBeras
          ? beratFitrahBerasCentiKg
          : 0;

  int get effectiveMaal => hasKategori(ZiswafConstants.kategoriMaal) ? nominalMaal : 0;
  int get effectiveInfaq => hasKategori(ZiswafConstants.kategoriInfaq) ? nominalInfaq : 0;
  int get effectiveWakaf => hasKategori(ZiswafConstants.kategoriWakaf) ? nominalWakaf : 0;
  int get effectiveFidyah => hasKategori(ZiswafConstants.kategoriFidyah) ? nominalFidyah : 0;

  int get totalNominalUang =>
      effectiveFitrahUang + effectiveMaal + effectiveInfaq + effectiveWakaf + effectiveFidyah;

  bool get needsBuktiTransfer =>
      nominalTransfer > 0 || metodePembayaran == ZiswafConstants.metodeTransfer;

  TransaksiFormState copyWith({
    TarifAcuan? tarif,
    String? tempatTinggal,
    String? namaMuzakkiPerwakilan,
    Set<String>? selectedKategori,
    int? jumlahJiwaFitrah,
    List<String>? namaMuzakkiFitrah,
    bool? bayarFitrahUang,
    bool? bayarFitrahBeras,
    int? nominalFitrahUang,
    int? beratFitrahBerasCentiKg,
    int? nominalMaal,
    int? nominalInfaq,
    int? nominalWakaf,
    int? jumlahHariFidyah,
    List<String>? namaMuzakkiFidyah,
    int? nominalFidyah,
    String? metodePembayaran,
    int? nominalTunai,
    int? nominalTransfer,
    String? localBuktiImagePath,
    bool clearBuktiImage = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransaksiFormState(
      tarif: tarif ?? this.tarif,
      tempatTinggal: tempatTinggal ?? this.tempatTinggal,
      namaMuzakkiPerwakilan: namaMuzakkiPerwakilan ?? this.namaMuzakkiPerwakilan,
      selectedKategori: selectedKategori ?? this.selectedKategori,
      jumlahJiwaFitrah: jumlahJiwaFitrah ?? this.jumlahJiwaFitrah,
      namaMuzakkiFitrah: namaMuzakkiFitrah ?? this.namaMuzakkiFitrah,
      bayarFitrahUang: bayarFitrahUang ?? this.bayarFitrahUang,
      bayarFitrahBeras: bayarFitrahBeras ?? this.bayarFitrahBeras,
      nominalFitrahUang: nominalFitrahUang ?? this.nominalFitrahUang,
      beratFitrahBerasCentiKg: beratFitrahBerasCentiKg ?? this.beratFitrahBerasCentiKg,
      nominalMaal: nominalMaal ?? this.nominalMaal,
      nominalInfaq: nominalInfaq ?? this.nominalInfaq,
      nominalWakaf: nominalWakaf ?? this.nominalWakaf,
      jumlahHariFidyah: jumlahHariFidyah ?? this.jumlahHariFidyah,
      namaMuzakkiFidyah: namaMuzakkiFidyah ?? this.namaMuzakkiFidyah,
      nominalFidyah: nominalFidyah ?? this.nominalFidyah,
      metodePembayaran: metodePembayaran ?? this.metodePembayaran,
      nominalTunai: nominalTunai ?? this.nominalTunai,
      nominalTransfer: nominalTransfer ?? this.nominalTransfer,
      localBuktiImagePath:
          clearBuktiImage ? null : (localBuktiImagePath ?? this.localBuktiImagePath),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final class TransaksiFormNotifier extends AutoDisposeNotifier<TransaksiFormState> {
  @override
  TransaksiFormState build() {
    final cached = ref.read(tarifRepositoryProvider).getCachedOrDefault();
    final initial = _syncPayment(
      TransaksiFormState(
        tarif: cached,
        nominalFitrahUang: ZiswafCalculator.autoFitrahUang(1, cached.fitrahUangPerJiwa),
      ),
    );
    unawaited(Future<void>.microtask(_refreshTarif));
    return initial;
  }

  Future<void> _refreshTarif() async {
    final latest = await ref.read(tarifRepositoryProvider).fetchLatest();
    final updatedFitrahUang = state.bayarFitrahUang
        ? ZiswafCalculator.autoFitrahUang(state.jumlahJiwaFitrah, latest.fitrahUangPerJiwa)
        : state.nominalFitrahUang;
    final updatedFitrahBeras = state.bayarFitrahBeras
        ? ZiswafCalculator.autoFitrahBerasCentiKg(
            state.jumlahJiwaFitrah,
            latest.fitrahBerasPerJiwaCentiKg,
          )
        : state.beratFitrahBerasCentiKg;
    final updatedFidyah = state.jumlahHariFidyah > 0
        ? ZiswafCalculator.autoFidyahUang(state.jumlahHariFidyah, latest.fidyahUangPerHari)
        : state.nominalFidyah;

    state = _syncPayment(
      state.copyWith(
        tarif: latest,
        nominalFitrahUang: updatedFitrahUang,
        beratFitrahBerasCentiKg: updatedFitrahBeras,
        nominalFidyah: updatedFidyah,
      ),
    );
  }

  TransaksiFormState _syncPayment(TransaksiFormState next) {
    final total = next.totalNominalUang;
    if (next.metodePembayaran == ZiswafConstants.metodeTunai) {
      return next.copyWith(nominalTunai: total, nominalTransfer: 0);
    }
    if (next.metodePembayaran == ZiswafConstants.metodeTransfer) {
      return next.copyWith(nominalTunai: 0, nominalTransfer: total);
    }
    return next;
  }

  void setTempatTinggal(String wilayah) {
    state = state.copyWith(tempatTinggal: wilayah, clearError: true);
  }

  void setNamaMuzakkiPerwakilan(String nama) {
    state = state.copyWith(namaMuzakkiPerwakilan: nama, clearError: true);
  }

  void toggleKategori(String kategori) {
    final nextSet = Set<String>.from(state.selectedKategori);
    if (nextSet.contains(kategori)) {
      nextSet.remove(kategori);
    } else {
      nextSet.add(kategori);
    }
    var next = state.copyWith(selectedKategori: nextSet, clearError: true);
    if (kategori == ZiswafConstants.kategoriFidyah &&
        nextSet.contains(kategori) &&
        next.jumlahHariFidyah == 0) {
      next = next.copyWith(
        jumlahHariFidyah: 1,
        nominalFidyah: ZiswafCalculator.autoFidyahUang(1, next.tarif.fidyahUangPerHari),
      );
    }
    state = _syncPayment(next);
  }

  void setJumlahJiwaFitrah(int jumlah) {
    final safe = jumlah < 0 ? 0 : jumlah;
    final autoUang = state.bayarFitrahUang
        ? ZiswafCalculator.autoFitrahUang(safe, state.tarif.fitrahUangPerJiwa)
        : 0;
    final autoBeras = state.bayarFitrahBeras
        ? ZiswafCalculator.autoFitrahBerasCentiKg(
            safe,
            state.tarif.fitrahBerasPerJiwaCentiKg,
          )
        : 0;
    state = _syncPayment(
      state.copyWith(
        jumlahJiwaFitrah: safe,
        nominalFitrahUang: autoUang,
        beratFitrahBerasCentiKg: autoBeras,
        clearError: true,
      ),
    );
  }

  void toggleBayarFitrahUang(bool enabled) {
    final autoUang = enabled
        ? ZiswafCalculator.autoFitrahUang(
            state.jumlahJiwaFitrah,
            state.tarif.fitrahUangPerJiwa,
          )
        : 0;
    state = _syncPayment(
      state.copyWith(
        bayarFitrahUang: enabled,
        nominalFitrahUang: autoUang,
        clearError: true,
      ),
    );
  }

  void toggleBayarFitrahBeras(bool enabled) {
    final autoBeras = enabled
        ? ZiswafCalculator.autoFitrahBerasCentiKg(
            state.jumlahJiwaFitrah,
            state.tarif.fitrahBerasPerJiwaCentiKg,
          )
        : 0;
    state = _syncPayment(
      state.copyWith(
        bayarFitrahBeras: enabled,
        beratFitrahBerasCentiKg: autoBeras,
        clearError: true,
      ),
    );
  }

  /// Override manual nominal fitrah uang oleh petugas.
  void setManualFitrahUang(int amount) {
    state = _syncPayment(
      state.copyWith(nominalFitrahUang: amount < 0 ? 0 : amount, clearError: true),
    );
  }

  /// Override manual berat beras fitrah (centi-kg) oleh petugas.
  void setManualFitrahBerasCentiKg(int centiKg) {
    state = state.copyWith(
      beratFitrahBerasCentiKg: centiKg < 0 ? 0 : centiKg,
      clearError: true,
    );
  }

  void addNamaFitrah(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    state = state.copyWith(
      namaMuzakkiFitrah: <String>[...state.namaMuzakkiFitrah, clean],
    );
  }

  void removeNamaFitrahAt(int index) {
    final list = List<String>.from(state.namaMuzakkiFitrah);
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      state = state.copyWith(namaMuzakkiFitrah: list);
    }
  }

  void setNominalMaal(int amount) {
    state = _syncPayment(state.copyWith(nominalMaal: amount < 0 ? 0 : amount, clearError: true));
  }

  void setNominalInfaq(int amount) {
    state = _syncPayment(state.copyWith(nominalInfaq: amount < 0 ? 0 : amount, clearError: true));
  }

  void setNominalWakaf(int amount) {
    state = _syncPayment(state.copyWith(nominalWakaf: amount < 0 ? 0 : amount, clearError: true));
  }

  void setJumlahHariFidyah(int hari) {
    final safe = hari < 0 ? 0 : hari;
    final autoFidyah = ZiswafCalculator.autoFidyahUang(safe, state.tarif.fidyahUangPerHari);
    state = _syncPayment(
      state.copyWith(
        jumlahHariFidyah: safe,
        nominalFidyah: autoFidyah,
        clearError: true,
      ),
    );
  }

  /// Override manual nominal fidyah oleh petugas.
  void setManualFidyah(int amount) {
    state = _syncPayment(
      state.copyWith(nominalFidyah: amount < 0 ? 0 : amount, clearError: true),
    );
  }

  void addNamaFidyah(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    state = state.copyWith(
      namaMuzakkiFidyah: <String>[...state.namaMuzakkiFidyah, clean],
    );
  }

  void removeNamaFidyahAt(int index) {
    final list = List<String>.from(state.namaMuzakkiFidyah);
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      state = state.copyWith(namaMuzakkiFidyah: list);
    }
  }

  void setMetodePembayaran(String metode) {
    var next = state.copyWith(metodePembayaran: metode, clearError: true);
    if (metode == ZiswafConstants.metodeKombinasi) {
      final total = next.totalNominalUang;
      final half = total ~/ 2;
      next = next.copyWith(
        nominalTunai: half,
        nominalTransfer: total - half,
      );
      state = next;
      return;
    }
    state = _syncPayment(next);
  }

  void setNominalTunai(int amount) {
    final safe = amount < 0 ? 0 : amount;
    if (state.metodePembayaran == ZiswafConstants.metodeKombinasi) {
      final remaining = state.totalNominalUang - safe;
      state = state.copyWith(
        nominalTunai: safe,
        nominalTransfer: remaining > 0 ? remaining : 0,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(nominalTunai: safe, clearError: true);
  }

  void setNominalTransfer(int amount) {
    final safe = amount < 0 ? 0 : amount;
    if (state.metodePembayaran == ZiswafConstants.metodeKombinasi) {
      final remaining = state.totalNominalUang - safe;
      state = state.copyWith(
        nominalTransfer: safe,
        nominalTunai: remaining > 0 ? remaining : 0,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(nominalTransfer: safe, clearError: true);
  }

  void setLocalBuktiImagePath(String? path) {
    state = state.copyWith(
      localBuktiImagePath: path,
      clearBuktiImage: path == null,
      clearError: true,
    );
  }

  Future<Transaksi?> submit(AuthUser petugas) async {
    final snapshot = ZiswafInputSnapshot(
      tempatTinggal: state.tempatTinggal,
      namaMuzakkiPerwakilan: state.namaMuzakkiPerwakilan,
      nominalFitrahUang: state.effectiveFitrahUang,
      beratFitrahBerasCentiKg: state.effectiveFitrahBerasCentiKg,
      nominalMaal: state.effectiveMaal,
      nominalInfaq: state.effectiveInfaq,
      nominalWakaf: state.effectiveWakaf,
      nominalFidyah: state.effectiveFidyah,
      metodePembayaran: state.metodePembayaran,
      nominalTunai: state.nominalTunai,
      nominalTransfer: state.nominalTransfer,
    );

    final validationError = ZiswafCalculator.validate(snapshot);
    if (validationError != null) {
      state = state.copyWith(errorMessage: validationError);
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    final payload = CreateTransaksiPayload(
      tempatTinggal: state.tempatTinggal,
      namaMuzakkiPerwakilan: state.namaMuzakkiPerwakilan.trim(),
      pilihanZiswaf: state.selectedKategori.toList(growable: false),
      jumlahJiwaFitrah:
          state.hasKategori(ZiswafConstants.kategoriFitrah) ? state.jumlahJiwaFitrah : 0,
      namaMuzakkiFitrah:
          state.hasKategori(ZiswafConstants.kategoriFitrah) ? state.namaMuzakkiFitrah : const [],
      nominalFitrahUang: state.effectiveFitrahUang,
      beratFitrahBerasCentiKg: state.effectiveFitrahBerasCentiKg,
      nominalMaal: state.effectiveMaal,
      nominalInfaq: state.effectiveInfaq,
      nominalWakaf: state.effectiveWakaf,
      namaMuzakkiFidyah:
          state.hasKategori(ZiswafConstants.kategoriFidyah) ? state.namaMuzakkiFidyah : const [],
      jumlahHariFidyah:
          state.hasKategori(ZiswafConstants.kategoriFidyah) ? state.jumlahHariFidyah : 0,
      nominalFidyah: state.effectiveFidyah,
      metodePembayaran: state.metodePembayaran,
      nominalTunai: state.nominalTunai,
      nominalTransfer: state.nominalTransfer,
      localBuktiImagePath: state.nominalTransfer > 0 ? state.localBuktiImagePath : null,
    );

    final result = await ref.read(transaksiRepositoryProvider).submitTransaksi(
          payload: payload,
          petugas: petugas,
        );

    switch (result) {
      case AppSuccess<Transaksi>(:final value):
        state = state.copyWith(isSubmitting: false);
        return value;
      case AppError<Transaksi>(:final message):
        state = state.copyWith(isSubmitting: false, errorMessage: message);
        return null;
    }
  }
}

final transaksiFormNotifierProvider =
    NotifierProvider.autoDispose<TransaksiFormNotifier, TransaksiFormState>(
  TransaksiFormNotifier.new,
);
