import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result/app_result.dart';
import '../../../data/models/printer_settings.dart';
import '../../../data/providers.dart';

final class PrinterSettingsState {
  const PrinterSettingsState({
    required this.settings,
    this.pairedDevices = const <BluetoothPrinterDevice>[],
    this.isScanning = false,
    this.isBusy = false,
    this.isConnected = false,
    this.statusMessage,
    this.errorMessage,
  });

  final PrinterSettings settings;
  final List<BluetoothPrinterDevice> pairedDevices;
  final bool isScanning;
  final bool isBusy;
  final bool isConnected;
  final String? statusMessage;
  final String? errorMessage;

  PrinterSettingsState copyWith({
    PrinterSettings? settings,
    List<BluetoothPrinterDevice>? pairedDevices,
    bool? isScanning,
    bool? isBusy,
    bool? isConnected,
    String? statusMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return PrinterSettingsState(
      settings: settings ?? this.settings,
      pairedDevices: pairedDevices ?? this.pairedDevices,
      isScanning: isScanning ?? this.isScanning,
      isBusy: isBusy ?? this.isBusy,
      isConnected: isConnected ?? this.isConnected,
      statusMessage: clearMessages ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final class PrinterSettingsNotifier extends Notifier<PrinterSettingsState> {
  @override
  PrinterSettingsState build() {
    final repo = ref.read(printerRepositoryProvider);
    final initial = PrinterSettingsState(settings: repo.loadSettings());
    unawaited(Future<void>.microtask(_checkConnectionStatus));
    return initial;
  }

  Future<void> _checkConnectionStatus() async {
    final connected = await ref.read(printerRepositoryProvider).isConnected();
    state = state.copyWith(isConnected: connected);
  }

  Future<void> scanPairedDevices() async {
    state = state.copyWith(isScanning: true, clearMessages: true);
    final result = await ref.read(printerRepositoryProvider).scanPairedPrinters();
    switch (result) {
      case AppSuccess<List<BluetoothPrinterDevice>>(:final value):
        state = state.copyWith(
          isScanning: false,
          pairedDevices: value,
          statusMessage: value.isEmpty
              ? 'Tidak ada perangkat Bluetooth ter-pair. Lakukan pairing printer di Pengaturan Android terlebih dahulu.'
              : 'Ditemukan ${value.length} perangkat Bluetooth ter-pair.',
        );
      case AppError<List<BluetoothPrinterDevice>>(:final message):
        state = state.copyWith(isScanning: false, errorMessage: message);
    }
  }

  Future<void> connectDevice(BluetoothPrinterDevice device) async {
    state = state.copyWith(isBusy: true, clearMessages: true);
    final result = await ref.read(printerRepositoryProvider).connectAndSave(device);
    switch (result) {
      case AppSuccess<PrinterSettings>(:final value):
        state = state.copyWith(
          isBusy: false,
          settings: value,
          isConnected: true,
          statusMessage: 'Terhubung & disimpan: ${device.name} (${device.macAddress})',
        );
      case AppError<PrinterSettings>(:final message):
        state = state.copyWith(isBusy: false, isConnected: false, errorMessage: message);
    }
  }

  Future<void> setPaperWidth(int widthMm) async {
    final updated = await ref.read(printerRepositoryProvider).savePaperWidth(widthMm);
    state = state.copyWith(
      settings: updated,
      statusMessage: 'Lebar kertas diatur ke ${updated.paperWidthMm}mm (${updated.maxCols} kolom).',
      errorMessage: null,
    );
  }

  Future<void> setAutoPrint(bool enabled) async {
    final updated = await ref.read(printerRepositoryProvider).saveAutoPrint(enabled);
    state = state.copyWith(settings: updated);
  }

  Future<void> testPrint() async {
    state = state.copyWith(isBusy: true, clearMessages: true);
    final result = await ref.read(printerRepositoryProvider).testPrint();
    switch (result) {
      case AppSuccess<void>():
        state = state.copyWith(
          isBusy: false,
          isConnected: true,
          statusMessage: 'Tes print berhasil dikirim ke printer thermal!',
        );
      case AppError<void>(:final message):
        state = state.copyWith(isBusy: false, errorMessage: message);
    }
  }
}

final printerSettingsNotifierProvider =
    NotifierProvider<PrinterSettingsNotifier, PrinterSettingsState>(
  PrinterSettingsNotifier.new,
);
