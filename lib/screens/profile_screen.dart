import 'package:flutter/material.dart';

import '../data/mock_wallet.dart';
import '../data/wallet_repository.dart';
import '../models/retailer_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'register_screen.dart';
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
          const _SectionLabel('Retailer'),
          _RetailerSection(repository: repository),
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

/// "Set up my store" until a retailer profile exists, then the
/// register and dashboard entries for that store.
class _RetailerSection extends StatelessWidget {
  const _RetailerSection({required this.repository});

  final WalletRepository repository;

  Future<void> _setUpStore(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Set up your store'),
        content: TextField(
          key: const Key('store-name-field'),
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Store name',
            hintText: 'e.g. Corner Market',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('store-create'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    try {
      await repository.createRetailer(name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: AppColors.accentEmerald,
          content: Text('$name is ready to take Sparely payments'),
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: const Color(0xFFB91C1C),
          content: Text('$e'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RetailerProfile?>(
      stream: repository.watchRetailerProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data;
        if (profile == null) {
          return _MenuTile(
            key: const Key('setup-store'),
            icon: Icons.storefront_rounded,
            title: 'Set up my store',
            subtitle: 'Take Sparely payments at your register',
            onTap: () => _setUpStore(context),
          );
        }
        return Column(
          children: [
            _MenuTile(
              key: const Key('open-register'),
              icon: Icons.point_of_sale_rounded,
              title: 'Open register',
              subtitle: profile.name,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RegisterScreen(repository: repository),
                ),
              ),
            ),
            _MenuTile(
              key: const Key('open-dashboard'),
              icon: Icons.insights_rounded,
              title: 'Store dashboard',
              subtitle: 'Sales, rewards, and settings',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DashboardScreen(repository: repository),
                ),
              ),
            ),
          ],
        );
      },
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
    super.key,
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
