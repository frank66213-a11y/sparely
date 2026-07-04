import 'dart:async';

import 'package:flutter/material.dart';

import '../data/wallet_repository.dart';
import '../services/hce_channel.dart';
import '../theme/app_theme.dart';

/// The customer's checkout identity screen. While it's open the phone
/// broadcasts a short-lived tap token over NFC (Apple Pay-style); the
/// same token shows as a 6-character code the cashier can type on
/// registers without NFC. Closing the screen stops broadcasting.
class TapToPayScreen extends StatefulWidget {
  const TapToPayScreen({
    super.key,
    required this.repository,
    this.hce = const HceChannel(),
  });

  final WalletRepository repository;
  final HceChannel hce;

  @override
  State<TapToPayScreen> createState() => _TapToPayScreenState();
}

class _TapToPayScreenState extends State<TapToPayScreen> {
  TapToken? _token;
  String? _error;
  bool _nfcAvailable = false;
  int _secondsLeft = 0;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    widget.hce.clearTapToken();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _token = null;
      _error = null;
    });
    _countdown?.cancel();

    _nfcAvailable = await widget.hce.isNfcAvailable();
    try {
      final token = await widget.repository.createTapToken();
      await widget.hce.setTapToken(token.token);
      if (!mounted) return;
      setState(() {
        _token = token;
        _secondsLeft = token.expiresInSeconds;
      });
      _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _secondsLeft--);
        if (_secondsLeft <= 0) _start(); // Token expired: mint a fresh one.
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not get a tap code. $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tap to Pay')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _error != null
                ? _ErrorState(message: _error!, onRetry: _start)
                : _token == null
                    ? const CircularProgressIndicator()
                    : _TokenView(
                        token: _token!.token,
                        secondsLeft: _secondsLeft,
                        nfcAvailable: _nfcAvailable,
                        onRefresh: _start,
                      ),
          ),
        ),
      ),
    );
  }
}

class _TokenView extends StatelessWidget {
  const _TokenView({
    required this.token,
    required this.secondsLeft,
    required this.nfcAvailable,
    required this.onRefresh,
  });

  final String token;
  final int secondsLeft;
  final bool nfcAvailable;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryBlue, AppColors.primaryBlueDark],
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.contactless_rounded,
            color: Colors.white,
            size: 64,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          nfcAvailable
              ? 'Hold your phone near the register'
              : 'NFC is unavailable on this device',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          nfcAvailable
              ? 'Or give the cashier this code:'
              : 'Give the cashier this code instead:',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Container(
          key: const Key('tap-code'),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            token.split('').join(' '),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              color: AppColors.primaryBlue,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Refreshes in ${secondsLeft}s',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('New code'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryBlue,
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.error_outline_rounded,
            color: Color(0xFFB91C1C), size: 48),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onRetry,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
          ),
          child: const Text('Try again'),
        ),
      ],
    );
  }
}
