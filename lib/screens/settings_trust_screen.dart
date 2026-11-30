import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/auth_service.dart';
import '../services/native_bridge.dart';
import 'legal_hub_screen.dart';
import 'privacy_corner_screen.dart';
import 'welcome_signin_screen.dart';

/// Read-only Settings & Trust Hub providing Privacy Corner, Legal Suite,
/// Support Contact, Play Store sharing/rating, and live app version footer.
class SettingsTrustScreen extends StatefulWidget {
  const SettingsTrustScreen({super.key});

  @override
  State<SettingsTrustScreen> createState() => _SettingsTrustScreenState();
}

class _SettingsTrustScreenState extends State<SettingsTrustScreen> {
  static const String _supportEmail = 'nkbhagatkar@gmail.com';
  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.doomsblocker.app';

  String _versionLabel = 'Version 1.0.0';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final label = await NativeBridge.getAppVersionLabel();
    if (!mounted) return;
    setState(() {
      _versionLabel = label;
    });
  }

  Future<void> _openSupportEmail(String subject) async {
    final ok = await NativeBridge.openSupportEmail(
      email: _supportEmail,
      subject: subject,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No email app found. Contact us at $_supportEmail'),
        ),
      );
    }
  }

  Future<void> _openPlayStore() async {
    final ok = await NativeBridge.openExternalUrl(_playStoreUrl);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open Google Play Store.')),
      );
    }
  }

  Future<void> _shareApp() async {
    await Share.share(
      'Stop doomscrolling while keeping educational lectures & study sessions free! Try DoomsBlocker on Google Play: $_playStoreUrl',
      subject: 'Try DoomsBlocker',
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Account & Data?',
          style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This will permanently delete your DoomsBlocker cloud account record from Firebase. Active Google Play subscriptions can still be managed in the Play Store.',
          style: TextStyle(color: Color(0xFF475569), fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await AuthService().deleteAccountAndData();
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeSignInScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign out and sign back in, then try deleting again (or email $_supportEmail).'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Settings & Trust',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0F172A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: () => _openSupportEmail('DoomsBlocker Help Request'),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
              label: const Text(
                'Help',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          18,
          10,
          18,
          28 + MediaQuery.of(context).padding.bottom,
        ),
        children: [
          _buildGroupCard([
            _SettingsRow(
              icon: Icons.lock_outline_rounded,
              iconColor: const Color(0xFF10B981),
              title: 'Privacy Corner',
              subtitle: 'On-device safety & Banking/UPI immunity',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyCornerScreen()),
                );
              },
            ),
          ]),
          const SizedBox(height: 14),
          _buildGroupCard([
            _SettingsRow(
              icon: Icons.feedback_outlined,
              iconColor: const Color(0xFF0EA5E9),
              title: 'Send Feedback',
              subtitle: 'Share suggestions or report an issue',
              onTap: () => _openSupportEmail('DoomsBlocker Feedback'),
            ),
            _SettingsRow(
              icon: Icons.share_outlined,
              iconColor: const Color(0xFF8B5CF6),
              title: 'Share DoomsBlocker with a friend',
              onTap: _shareApp,
            ),
            _SettingsRow(
              icon: Icons.star_outline_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: 'Rate us on Play Store',
              onTap: _openPlayStore,
            ),
          ]),
          const SizedBox(height: 14),
          _buildGroupCard([
            _SettingsRow(
              icon: Icons.info_outline_rounded,
              iconColor: const Color(0xFF64748B),
              title: 'Legal',
              subtitle: 'Terms of Use, Privacy Policy & Payment Policy',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LegalHubScreen()),
                );
              },
            ),
          ]),
          const SizedBox(height: 14),
          _buildGroupCard([
            _SettingsRow(
              icon: Icons.logout_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: 'Sign Out',
              subtitle: AuthService().currentUserEmail ?? 'Signed in with Google',
              onTap: () async {
                await AuthService().signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WelcomeSignInScreen()),
                  (route) => false,
                );
              },
            ),
            _SettingsRow(
              icon: Icons.delete_forever_rounded,
              iconColor: const Color(0xFFEF4444),
              title: 'Delete Account & Cloud Data',
              subtitle: 'Permanently remove your Google account record',
              onTap: () => _confirmDeleteAccount(context),
            ),
          ]),
          const SizedBox(height: 28),
          Center(
            child: Text(
              _versionLabel,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(List<_SettingsRow> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: rows[i].iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(rows[i].icon, color: rows[i].iconColor, size: 20),
              ),
              title: Text(
                rows[i].title,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
              subtitle: rows[i].subtitle != null
                  ? Text(
                      rows[i].subtitle!,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    )
                  : null,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF94A3B8),
              ),
              onTap: rows[i].onTap,
            ),
            if (i < rows.length - 1)
              const Divider(
                height: 1,
                indent: 58,
                endIndent: 16,
                color: Color(0xFFF1F5F9),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingsRow {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
}
