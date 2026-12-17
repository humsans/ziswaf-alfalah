import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/formatters/rupiah_formatter.dart';
import '../../../core/validation/ziswaf_calculator.dart';
import '../../auth/presentation/auth_notifier.dart';
import 'kwitansi_detail_screen.dart';
import 'transaksi_form_notifier.dart';
import 'widgets/chip_name_input.dart';

final class TransaksiFormScreen extends ConsumerStatefulWidget {
  const TransaksiFormScreen({super.key});

  @override
  ConsumerState<TransaksiFormScreen> createState() => _TransaksiFormScreenState();
}

final class _TransaksiFormScreenState extends ConsumerState<TransaksiFormScreen> {
  final _namaPerwakilanCtrl = TextEditingController();
  final _fitrahUangCtrl = TextEditingController();
  final _fitrahBerasCtrl = TextEditingController();
  final _maalCtrl = TextEditingController();
  final _infaqCtrl = TextEditingController();
  final _wakafCtrl = TextEditingController();
  final _fidyahCtrl = TextEditingController();
  final _tunaiCtrl = TextEditingController();
  final _transferCtrl = TextEditingController();

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final initial = ref.read(transaksiFormNotifierProvider);
    _fitrahUangCtrl.text = initial.nominalFitrahUang.toString();
    _fitrahBerasCtrl.text = RupiahFormatter.formatCentiKgApi(initial.beratFitrahBerasCentiKg);
    _tunaiCtrl.text = initial.nominalTunai.toString();
    _transferCtrl.text = initial.nominalTransfer.toString();
  }

  @override
  void dispose() {
    _namaPerwakilanCtrl.dispose();
    _fitrahUangCtrl.dispose();
    _fitrahBerasCtrl.dispose();
    _maalCtrl.dispose();
    _infaqCtrl.dispose();
    _wakafCtrl.dispose();
    _fidyahCtrl.dispose();
    _tunaiCtrl.dispose();
    _transferCtrl.dispose();
    super.dispose();
  }

  void _syncController(TextEditingController ctrl, String nextValue) {
    if (ctrl.text != nextValue) {
      ctrl.value = TextEditingValue(
        text: nextValue,
        selection: TextSelection.collapsed(offset: nextValue.length),
      );
    }
  }

  Future<void> _pickBukti(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file != null && mounted) {
      ref.read(transaksiFormNotifierProvider.notifier).setLocalBuktiImagePath(file.path);
    }
  }

  Future<void> _submit() async {
    final session = ref.read(authNotifierProvider).valueOrNull;
    if (session == null) return;

    final transaksi =
        await ref.read(transaksiFormNotifierProvider.notifier).submit(session.user);
    if (transaksi == null || !mounted) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => KwitansiDetailScreen(
          transaksi: transaksi,
          autoPrintOnOpen: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transaksiFormNotifierProvider);
    final notifier = ref.read(transaksiFormNotifierProvider.notifier);

    // Sinkronkan controller saat auto-hitung berubah, tetap terbuka untuk override manual
    ref.listen<TransaksiFormState>(transaksiFormNotifierProvider, (prev, next) {
      if (prev?.nominalFitrahUang != next.nominalFitrahUang) {
        _syncController(_fitrahUangCtrl, next.nominalFitrahUang.toString());
      }
      if (prev?.beratFitrahBerasCentiKg != next.beratFitrahBerasCentiKg) {
        _syncController(
          _fitrahBerasCtrl,
          RupiahFormatter.formatCentiKgApi(next.beratFitrahBerasCentiKg),
        );
      }
      if (prev?.nominalFidyah != next.nominalFidyah) {
        _syncController(_fidyahCtrl, next.nominalFidyah.toString());
      }
      if (prev?.nominalTunai != next.nominalTunai) {
        _syncController(_tunaiCtrl, next.nominalTunai.toString());
      }
      if (prev?.nominalTransfer != next.nominalTransfer) {
        _syncController(_transferCtrl, next.nominalTransfer.toString());
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Transaksi ZISWAF'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: <Widget>[
          if (state.errorMessage != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: Text(
                state.errorMessage!,
                style: const TextStyle(color: Color(0xFF9F1239), fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 1. Identitas Muzakki & Wilayah
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    '1. Data Muzakki',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: state.tempatTinggal,
                    decoration: const InputDecoration(
                      labelText: 'Tempat Tinggal (Wilayah)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    items: <DropdownMenuItem<String>>[
                      for (final w in ZiswafConstants.wilayahList)
                        DropdownMenuItem<String>(value: w, child: Text(w)),
                    ],
                    onChanged: (v) {
                      if (v != null) notifier.setTempatTinggal(v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _namaPerwakilanCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: notifier.setNamaMuzakkiPerwakilan,
                    decoration: const InputDecoration(
                      labelText: 'Nama Muzakki Perwakilan',
                      hintText: 'Contoh: Bpk. Ahmad Fauzi',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Multi-pilih 5 Kategori ZISWAF
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    '2. Pilih Kategori ZISWAF (Bisa lebih dari satu)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _KategoriChip(
                        label: 'Zakat Fitrah',
                        selected: state.hasKategori(ZiswafConstants.kategoriFitrah),
                        onTap: () => notifier.toggleKategori(ZiswafConstants.kategoriFitrah),
                      ),
                      _KategoriChip(
                        label: 'Zakat Maal',
                        selected: state.hasKategori(ZiswafConstants.kategoriMaal),
                        onTap: () => notifier.toggleKategori(ZiswafConstants.kategoriMaal),
                      ),
                      _KategoriChip(
                        label: 'Infaq/Shadaqah',
                        selected: state.hasKategori(ZiswafConstants.kategoriInfaq),
                        onTap: () => notifier.toggleKategori(ZiswafConstants.kategoriInfaq),
                      ),
                      _KategoriChip(
                        label: 'Wakaf',
                        selected: state.hasKategori(ZiswafConstants.kategoriWakaf),
                        onTap: () => notifier.toggleKategori(ZiswafConstants.kategoriWakaf),
                      ),
                      _KategoriChip(
                        label: 'Fidyah',
                        selected: state.hasKategori(ZiswafConstants.kategoriFidyah),
                        onTap: () => notifier.toggleKategori(ZiswafConstants.kategoriFidyah),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3A. Zakat Fitrah
          if (state.hasKategori(ZiswafConstants.kategoriFitrah)) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Zakat Fitrah',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF047857),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Acuan: ${RupiahFormatter.formatRupiah(state.tarif.fitrahUangPerJiwa)}/jiwa • ${RupiahFormatter.formatCentiKgDisplay(state.tarif.fitrahBerasPerJiwaCentiKg)}/jiwa (bisa diedit manual)',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'Jumlah Jiwa',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: state.jumlahJiwaFitrah > 0
                              ? () => notifier.setJumlahJiwaFitrah(state.jumlahJiwaFitrah - 1)
                              : null,
                          icon: const Icon(Icons.remove),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${state.jumlahJiwaFitrah}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () =>
                              notifier.setJumlahJiwaFitrah(state.jumlahJiwaFitrah + 1),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ChipNameInput(
                      label: 'Daftar Nama Muzakki Fitrah',
                      hintText: 'Ketik nama lalu tekan Tambah',
                      names: state.namaMuzakkiFitrah,
                      onAdd: notifier.addNamaFitrah,
                      onRemoveAt: notifier.removeNamaFitrahAt,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Bayar Uang'),
                            value: state.bayarFitrahUang,
                            onChanged: (v) => notifier.toggleBayarFitrahUang(v ?? false),
                          ),
                        ),
                        Expanded(
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Bayar Beras'),
                            value: state.bayarFitrahBeras,
                            onChanged: (v) => notifier.toggleBayarFitrahBeras(v ?? false),
                          ),
                        ),
                      ],
                    ),
                    if (state.bayarFitrahUang) ...<Widget>[
                      const SizedBox(height: 8),
                      TextField(
                        controller: _fitrahUangCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) =>
                            notifier.setManualFitrahUang(int.tryParse(v) ?? 0),
                        decoration: const InputDecoration(
                          labelText: 'Nominal Fitrah Uang (Rp) — Editable',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ],
                    if (state.bayarFitrahBeras) ...<Widget>[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _fitrahBerasCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (v) => notifier.setManualFitrahBerasCentiKg(
                          RupiahFormatter.parseCentiKg(v),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Berat Fitrah Beras (kg) — Editable',
                          suffixText: 'kg',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3B. Maal / Infaq / Wakaf
          if (state.hasKategori(ZiswafConstants.kategoriMaal) ||
              state.hasKategori(ZiswafConstants.kategoriInfaq) ||
              state.hasKategori(ZiswafConstants.kategoriWakaf)) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Zakat Maal, Infaq & Wakaf',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    if (state.hasKategori(ZiswafConstants.kategoriMaal)) ...<Widget>[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _maalCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) => notifier.setNominalMaal(int.tryParse(v) ?? 0),
                        decoration: const InputDecoration(
                          labelText: 'Nominal Zakat Maal (Rp)',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ],
                    if (state.hasKategori(ZiswafConstants.kategoriInfaq)) ...<Widget>[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _infaqCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) => notifier.setNominalInfaq(int.tryParse(v) ?? 0),
                        decoration: const InputDecoration(
                          labelText: 'Nominal Infaq / Shadaqah (Rp)',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ],
                    if (state.hasKategori(ZiswafConstants.kategoriWakaf)) ...<Widget>[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _wakafCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) => notifier.setNominalWakaf(int.tryParse(v) ?? 0),
                        decoration: const InputDecoration(
                          labelText: 'Nominal Wakaf (Rp)',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3C. Fidyah
          if (state.hasKategori(ZiswafConstants.kategoriFidyah)) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Fidyah',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB45309),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Acuan: ${RupiahFormatter.formatRupiah(state.tarif.fidyahUangPerHari)}/hari (bisa diedit manual)',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'Jumlah Hari Fidyah',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: state.jumlahHariFidyah > 0
                              ? () => notifier.setJumlahHariFidyah(state.jumlahHariFidyah - 1)
                              : null,
                          icon: const Icon(Icons.remove),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${state.jumlahHariFidyah}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () =>
                              notifier.setJumlahHariFidyah(state.jumlahHariFidyah + 1),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ChipNameInput(
                      label: 'Nama Muzakki Fidyah',
                      hintText: 'Ketik nama lalu tekan Tambah',
                      names: state.namaMuzakkiFidyah,
                      onAdd: notifier.addNamaFidyah,
                      onRemoveAt: notifier.removeNamaFidyahAt,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _fidyahCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (v) => notifier.setManualFidyah(int.tryParse(v) ?? 0),
                      decoration: const InputDecoration(
                        labelText: 'Nominal Fidyah (Rp) — Editable',
                        prefixText: 'Rp ',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 4. Metode Pembayaran & Bukti Transfer
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    '3. Metode Pembayaran',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(
                        value: ZiswafConstants.metodeTunai,
                        label: Text('TUNAI'),
                      ),
                      ButtonSegment<String>(
                        value: ZiswafConstants.metodeTransfer,
                        label: Text('TRANSFER'),
                      ),
                      ButtonSegment<String>(
                        value: ZiswafConstants.metodeKombinasi,
                        label: Text('KOMBINASI'),
                      ),
                    ],
                    selected: <String>{state.metodePembayaran},
                    onSelectionChanged: (values) {
                      if (values.isNotEmpty) {
                        notifier.setMetodePembayaran(values.first);
                      }
                    },
                  ),
                  if (state.metodePembayaran == ZiswafConstants.metodeKombinasi) ...<Widget>[
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _tunaiCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (v) =>
                                notifier.setNominalTunai(int.tryParse(v) ?? 0),
                            decoration: const InputDecoration(
                              labelText: 'Tunai (Rp)',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _transferCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (v) =>
                                notifier.setNominalTransfer(int.tryParse(v) ?? 0),
                            decoration: const InputDecoration(
                              labelText: 'Transfer (Rp)',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (state.needsBuktiTransfer) ...<Widget>[
                    const SizedBox(height: 14),
                    const Text(
                      'Foto Bukti Transfer (Maks 10 MB)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    if (state.localBuktiImagePath != null) ...<Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(state.localBuktiImagePath!),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => unawaited(_pickBukti(ImageSource.camera)),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Kamera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => unawaited(_pickBukti(ImageSource.gallery)),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galeri'),
                          ),
                        ),
                      ],
                    ),
                    if (state.localBuktiImagePath != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => notifier.setLocalBuktiImagePath(null),
                          child: const Text(
                            'Hapus Foto',
                            style: TextStyle(color: Color(0xFFBE123C)),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Total Penerimaan',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      Text(
                        RupiahFormatter.formatRupiah(state.totalNominalUang),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                  if (state.effectiveFitrahBerasCentiKg > 0)
                    Chip(
                      label: Text(
                        RupiahFormatter.formatCentiKgDisplay(
                          state.effectiveFitrahBerasCentiKg,
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      backgroundColor: const Color(0xFFFEF3C7),
                      side: BorderSide.none,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: state.isSubmitting ? null : _submit,
                icon: state.isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  state.isSubmitting ? 'Menyimpan...' : 'Simpan & Buka Kwitansi',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _KategoriChip extends StatelessWidget {
  const _KategoriChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFFD1FAE5),
      checkmarkColor: const Color(0xFF047857),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? const Color(0xFF065F46) : const Color(0xFF334155),
      ),
    );
  }
}
