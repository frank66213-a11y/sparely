import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/wallet_repository.dart';
import '../services/nfc_reader_channel.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

enum _Stage { amounts, awaitCustomer, done }

/// The retailer POS flow (prototype's register, tap edition):
///
///   1. Cashier enters purchase total and cash tendered.
///   2. Register shows "Save $X.XX to Sparely?" and waits for the
///      customer to consent by tapping their phone (NFC) or giving
///      their 6-character code for the cashier to type.
///   3. processCheckout redeems the tap token server-side and credits
///      that customer's wallet; the register shows the confirmation.
///
/// Any signed-in user can run a register in the MVP; retailer
/// accounts, named stores, and bonus settings arrive in Phase 7.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.repository,
    this.reader,
  });

  final WalletRepository repository;

  /// Injectable for tests; defaults to the real NFC reader channel.
  final NfcReaderChannel? reader;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final NfcReaderChannel _reader = widget.reader ?? NfcReaderChannel();
  final _purchaseController = TextEditingController();
  final _cashController = TextEditingController();
  final _codeController = TextEditingController();

  _Stage _stage = _Stage.amounts;
  bool _nfcAvailable = false;
  bool _submitting = false;
  String? _error;
  int _purchaseCents = 0;
  int _cashCents = 0;
  CheckoutResult? _result;

  int get _changeCents => _cashCents - _purchaseCents;

  @override
  void initState() {
    super.initState();
    _reader.tokenStream.listen((token) {
      if (mounted && _stage == _Stage.awaitCustomer && !_submitting) {
        _redeem(token);
      }
    });
  }

  @override
  void dispose() {
    _reader.stopReading();
    _reader.dispose();
    _purchaseController.dispose();
    _cashController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _startAwaiting() async {
    final purchase = parseCents(_purchaseController.text);
    final cash = parseCents(_cashController.text);
    setState(() {
      _purchaseCents = purchase ?? 0;
      _cashCents = cash ?? 0;
      _error = null;
    });
    if (purchase == null || purchase <= 0) {
      setState(() => _error = 'Enter a valid purchase amount.');
      return;
    }
    if (cash == null || cash < purchase) {
      setState(() => _error = 'Cash paid must cover the purchase.');
      return;
    }
    if (cash == purchase) {
      setState(() => _error = 'Exact payment — no change to save.');
      return;
    }

    _nfcAvailable = await _reader.isNfcAvailable();
    if (_nfcAvailable) await _reader.startReading();
    if (!mounted) return;
    setState(() => _stage = _Stage.awaitCustomer);
  }

  Future<void> _redeem(String token) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await widget.repository.processCheckout(
        tapToken: token,
        purchaseCents: _purchaseCents,
        cashPaidCents: _cashCents,
      );
      await _reader.stopReading();
      if (!mounted) return;
      setState(() {
        _result = result;
        _stage = _Stage.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  static String _friendlyError(Object e) {
    if (e is CheckoutFailure) return e.message;
    return 'Something went wrong. Try again.';
  }

  void _reset() {
    _purchaseController.clear();
    _cashController.clear();
    _codeController.clear();
    setState(() {
      _stage = _Stage.amounts;
      _result = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: switch (_stage) {
              _Stage.amounts => _buildAmounts(),
              _Stage.awaitCustomer => _buildAwaitCustomer(),
              _Stage.done => _buildDone(),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAmounts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'New sale',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('pos-purchase'),
          controller: _purchaseController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
          ],
          decoration: _moneyDecoration('Purchase amount'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('pos-cash'),
          controller: _cashController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
          ],
          decoration: _moneyDecoration('Cash tendered'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('pos-continue'),
          onPressed: _startAwaiting,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text(
            'Continue',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildAwaitCustomer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryBlue, AppColors.primaryBlueDark],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                'Save ${dollars(_changeCents)} to Sparely?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Purchase ${dollars(_purchaseCents)} · '
                'Cash ${dollars(_cashCents)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Icon(
          _nfcAvailable
              ? Icons.contactless_rounded
              : Icons.keyboard_alt_outlined,
          size: 56,
          color: AppColors.primaryBlue,
        ),
        const SizedBox(height: 12),
        Text(
          _nfcAvailable
              ? 'Ask the customer to tap their phone on this device'
              : 'Enter the customer\'s tap code',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('pos-code'),
          controller: _codeController,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: 6,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: _nfcAvailable ? 'or type code' : 'ABC123',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          onSubmitted: (value) {
            if (value.trim().length == 6) _redeem(value.trim());
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('pos-redeem'),
          onPressed: _submitting
              ? null
              : () {
                  final code = _codeController.text.trim();
                  if (code.length == 6) {
                    _redeem(code);
                  } else {
                    setState(
                        () => _error = 'Tap codes are 6 characters long.');
                  }
                },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accentEmerald,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text(
                  'Send change to Sparely',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _submitting ? null : _reset,
          child: const Text(
            'Customer declined — cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildDone() {
    final result = _result!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Icon(
          Icons.check_circle_rounded,
          size: 72,
          color: AppColors.accentEmerald,
        ),
        const SizedBox(height: 16),
        Text(
          '${dollars(result.changeCents)} sent to Sparely',
          key: const Key('pos-success'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '+${dollars(result.rewardCents)} bonus for going digital'
          '${result.customerEmail != null ? '\n${result.customerEmail}' : ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('pos-new-sale'),
          onPressed: _reset,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text(
            'New sale',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  InputDecoration _moneyDecoration(String label) {
    return InputDecoration(
      labelText: label,
      prefixText: '\$ ',
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 2),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('pos-error'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFFB91C1C)),
      ),
    );
  }
}
