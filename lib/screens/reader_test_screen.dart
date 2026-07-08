import 'package:flutter/material.dart';

import '../services/nfc_reader_channel.dart';
import '../theme/app_theme.dart';

/// Dev-only hardware test: turns this device into an NFC reader so a
/// second phone's Tap to Pay screen can be tapped against it. Proves
/// the HCE broadcast -> AID routing -> APDU exchange actually works
/// on real hardware. Never calls processCheckout — reads a token and
/// shows it, nothing else. Not part of the shipped app; Phase 6
/// replaces this with the real retailer POS.
class ReaderTestScreen extends StatefulWidget {
  const ReaderTestScreen({super.key});

  @override
  State<ReaderTestScreen> createState() => _ReaderTestScreenState();
}

class _ReaderTestScreenState extends State<ReaderTestScreen> {
  final _reader = NfcReaderChannel();
  String? _lastToken;
  bool _nfcAvailable = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
    _reader.tokenStream.listen((token) {
      if (mounted) setState(() => _lastToken = token);
    });
  }

  Future<void> _init() async {
    final available = await _reader.isNfcAvailable();
    if (available) await _reader.startReading();
    if (mounted) {
      setState(() {
        _nfcAvailable = available;
        _ready = true;
      });
    }
  }

  @override
  void dispose() {
    _reader.stopReading();
    _reader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register (test)')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: !_ready
              ? const CircularProgressIndicator()
              : !_nfcAvailable
                  ? const Text(
                      'This device has no NFC — use it on the phone '
                      'meant to act as the register.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.contactless_rounded,
                          size: 64,
                          color: AppColors.primaryBlue,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Hold the customer\'s phone near the back of '
                          'this device',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_lastToken != null)
                          Container(
                            key: const Key('reader-token'),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            decoration: BoxDecoration(
                              color: AppColors.accentEmerald
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Token received:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _lastToken!,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                    color: AppColors.accentEmerald,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          const Text(
                            'Waiting for tap...',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }
}
