import 'dart:math';

import 'package:flutter/material.dart';

import '../data/mock_wallet.dart';
import '../data/wallet_repository.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'reader_test_screen.dart';
import 'tap_to_pay_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.repository,
    this.service = const AuthService(),
  });

  final WalletRepository repository;
  final AuthService service;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ProfileHeader(email: _email),
          const SizedBox(height: 24),
          const _SectionLabel('Account'),
          const _MenuTile(
            icon: Icons.person_outline_rounded,
            title: 'Account details',
            subtitle: 'Name, email, phone',
          ),
          _MenuTile(
            icon: Icons.contactless_rounded,
            title: 'Tap to Pay',
            subtitle: 'Identify yourself at the register',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TapToPayScreen(repository: repository),
              ),
            ),
          ),
          const _MenuTile(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Change alerts, rewards',
          ),
          const SizedBox(height: 16),
          const _SectionLabel('Developer'),
          _MenuTile(
            icon: Icons.nfc_rounded,
            title: 'Register (test)',
            subtitle: 'Read a nearby phone\'s tap token (hardware test)',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ReaderTestScreen()),
            ),
          ),
          _SimulateCheckoutTile(repository: repository),
          const SizedBox(height: 16),
          const _SectionLabel('Support'),
          const _MenuTile(
            icon: Icons.help_outline_rounded,
            title: 'Help & support',
            subtitle: 'FAQs, contact us',
          ),
          const _MenuTile(
            icon: Icons.info_outline_rounded,
            title: 'About Sparely',
            subtitle: 'Version 0.1.0 (prototype)',
          ),
          const SizedBox(height: 8),
          _SignOutButton(service: service),
        ],
      ),
    );
  }

  /// Real account email once signed in; mock fallback when Firebase
  /// isn't initialized (widget tests).
  String get _email {
    try {
      return service.currentUser?.email ?? MockWallet.userEmail;
    } catch (_) {
      return MockWallet.userEmail;
    }
  }
}

/// Dev-only stand-in for the Phase 6 POS: sends a random checkout's
/// coin change to this wallet through the processCheckout function.
class _SimulateCheckoutTile extends StatefulWidget {
  const _SimulateCheckoutTile({required this.repository});

  final WalletRepository repository;

  @override
  State<_SimulateCheckoutTile> createState() => _SimulateCheckoutTileState();
}

class _SimulateCheckoutTileState extends State<_SimulateCheckoutTile> {
  bool _busy = false;

  static const _merchants = [
    'Corner Market',
    'Daily Grind Coffee',
    'Sunrise Bakery',
    'GreenLeaf Grocers',
  ];

  Future<void> _run() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final rng = Random();
      // A purchase like $7.34, paid with whole-dollar cash above it.
      final purchase = 100 + rng.nextInt(1400);
      final cash = ((purchase / 100).ceil() + rng.nextInt(2)) * 100;
      final merchant = _merchants[rng.nextInt(_merchants.length)];

      final result = await widget.repository.processCheckout(
        purchaseCents: purchase,
        cashPaidCents: cash == purchase ? purchase + 100 : cash,
        merchant: merchant,
      );
      messenger.showSnackBar(SnackBar(
        backgroundColor: AppColors.accentEmerald,
        content: Text(
          '+\$${(result.changeCents / 100).toStringAsFixed(2)} change '
          '+\$${(result.rewardCents / 100).toStringAsFixed(2)} bonus '
          'from $merchant',
        ),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: const Color(0xFFB91C1C),
        content: Text('Checkout failed: $e'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          key: const Key('simulate-checkout'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accentEmerald.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: _busy
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.point_of_sale_rounded,
                    size: 20, color: AppColors.accentEmerald),
          ),
          title: const Text(
            'Simulate checkout',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: const Text(
            'Send random coin change to this wallet (dev)',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          trailing: const Icon(
            Icons.play_arrow_rounded,
            color: AppColors.accentEmerald,
          ),
          onTap: _busy ? null : _run,
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryBlue, AppColors.primaryBlueDark],
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              MockWallet.userInitials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MockWallet.userName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accentEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Member since June 2026',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentEmerald,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.primaryBlue),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
          onTap: onTap ?? () {},
        ),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.service});

  final AuthService service;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const Key('sign-out'),
      onPressed: () => service.signOut(),
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: const Text('Sign out'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFB91C1C),
        side: const BorderSide(color: Color(0xFFFECACA)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
