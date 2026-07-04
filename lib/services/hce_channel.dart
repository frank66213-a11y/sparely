import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridge to the native Android HCE service. Every call degrades
/// gracefully: on devices (or tests) without the channel, NFC simply
/// reports unavailable and the tap code fallback carries the flow.
class HceChannel {
  const HceChannel();

  @visibleForTesting
  static const channel = MethodChannel('sparely/hce');
  static const _channel = channel;

  Future<bool> isNfcAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isNfcAvailable') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> setTapToken(String token) async {
    try {
      await _channel.invokeMethod<void>('setTapToken', {'token': token});
    } on MissingPluginException {
      // No native side (tests / unsupported platform); code fallback only.
    }
  }

  Future<void> clearTapToken() async {
    try {
      await _channel.invokeMethod<void>('clearTapToken');
    } on MissingPluginException {
      // Nothing to clear.
    }
  }
}
