import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Puts this device into NFC reader mode to read another phone's tap
/// token — the register side of the Phase 5 hardware test. Not part
/// of the real product; Phase 6 replaces this with the retailer POS.
class NfcReaderChannel {
  NfcReaderChannel();

  @visibleForTesting
  static const channel = MethodChannel('sparely/nfc_reader');
  static const _channel = channel;

  final _tokenController = StreamController<String>.broadcast();

  /// Emits each token read from a tapped phone.
  Stream<String> get tokenStream => _tokenController.stream;

  Future<bool> isNfcAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isNfcAvailable') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> startReading() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onTagRead') {
        final token = (call.arguments as Map)['token'] as String?;
        if (token != null) _tokenController.add(token);
      }
    });
    try {
      await _channel.invokeMethod<void>('startReading');
    } on MissingPluginException {
      // No native NFC support; nothing to start.
    }
  }

  Future<void> stopReading() async {
    try {
      await _channel.invokeMethod<void>('stopReading');
    } on MissingPluginException {
      // Nothing to stop.
    }
    _channel.setMethodCallHandler(null);
  }

  void dispose() => _tokenController.close();
}
