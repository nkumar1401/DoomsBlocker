import 'package:flutter/material.dart';

/// Plain-language transparency screen explaining DoomsBlocker's local-only
/// architecture, Banking/UPI immunity (Invariant 6), and permission scope.
class PrivacyCornerScreen extends StatelessWidget {
  const PrivacyCornerScreen({super.key});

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
          'Privacy Corner',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          18,
          8,
          18,
          24 + MediaQuery.of(context).padding.bottom,
        ),
        children: [
          _buildHeroBanner(),
          const SizedBox(height: 16),
          _buildSafetyCard(
            icon: Icons.phonelink_lock_rounded,
            accent: const Color(0xFF10B981),
            title: '100% On-Device Focus & Minimal Account Sync',
            points: const [
              'All timers, blocked channels, PINs, and study logs stay strictly inside your phone\'s private storage.',
              'Only your Google Sign-In email, user ID, and 9-day trial start date are synced over HTTPS to Firebase so you can restore Kids Mode purchases.',
              'Zero analytics SDKs, zero watch history uploads, and you can delete your account anytime in Settings & Trust.',
            ],
          ),
          const SizedBox(height: 14),
          _buildSafetyCard(
            icon: Icons.account_balance_rounded,
            accent: const Color(0xFF0EA5E9),
            title: 'Banking & UPI Immunity',
            points: const [
              'DoomsBlocker strictly ignores Google Pay, PhonePe, Paytm, BHIM UPI, banking apps, and 2FA authenticators.',
              'When a payment or banking app opens, DoomsBlocker immediately returns without scanning screens, reading text, or touching PIN pads.',
              'Zero payment credentials, OTPs, or financial details are ever accessed.',
            ],
          ),
          const SizedBox(height: 14),
          _buildSafetyCard(
            icon: Icons.verified_user_rounded,
            accent: const Color(0xFF8B5CF6),
            title: 'Why Permissions Are Used',
            points: const [
              'Accessibility Service: Used solely to distinguish vertical Shorts/Reels from long-form educational lectures so your study videos are never blocked.',
              'Usage Access: Used to measure daily game time limits and enforce Kids Mode / Study Zone app locks.',
              'Display Over Other Apps: Shows the smooth 5-second countdown lock overlay when a daily limit is reached.',
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.shield_rounded,
              color: Color(0xFF10B981),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Data Stays Yours',
                  style: TextStyle(
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Built local-first for students, parents, and libraries with zero external data collection.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyCard({
    required IconData icon,
    required Color accent,
    required String title,
    required List<String> points,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final point in points) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Icon(Icons.circle, size: 6, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    point,
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
            if (point != points.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
