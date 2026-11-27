import 'package:flutter/material.dart';

class _LegalSection {
  final String heading;
  final String body;
  const _LegalSection(this.heading, this.body);
}

class _LegalDoc {
  final String title;
  final String subtitle;
  final List<_LegalSection> sections;
  const _LegalDoc({
    required this.title,
    required this.subtitle,
    required this.sections,
  });
}

/// Offline-readable Legal Suite hub presenting Terms of Use, Privacy Policy,
/// and Payment Policy aligned with DoomsBlocker specifications and Invariant 7.
class LegalHubScreen extends StatelessWidget {
  const LegalHubScreen({super.key});

  static const String supportEmail = 'nkbhagatkar@gmail.com';

  static const List<_LegalDoc> _docs = [
    _LegalDoc(
      title: 'Terms of Use',
      subtitle: 'Rules for Adult Focus Mode, Kids Mode & Study Zone',
      sections: [
        _LegalSection(
          '1. Acceptance of Terms',
          'By installing or using DoomsBlocker, you agree to these Terms of Use. DoomsBlocker is a local-first digital wellbeing, parental control, and library focus application.',
        ),
        _LegalSection(
          '2. Intended Use & Parental Responsibility',
          'Adult Focus Mode and Library Study Zone are designed for personal self-control. Kids Mode is intended for parents or legal guardians managing a child\'s device usage with a 4-digit Parent PIN.',
        ),
        _LegalSection(
          '3. Educational Content & Service Availability',
          'DoomsBlocker strives to permit long-form educational playback while restricting short-form feeds and marked games. You remain responsible for keeping required Android permissions enabled for enforcement to function.',
        ),
        _LegalSection(
          '4. Contact',
          'For questions regarding these terms, contact us at $supportEmail.',
        ),
      ],
    ),
    _LegalDoc(
      title: 'Privacy Policy',
      subtitle: 'Local-first storage, zero cloud tracking & banking immunity',
      sections: [
        _LegalSection(
          '1. Minimal Account & Local-First Data',
          'DoomsBlocker processes all timers, blocked channel lists, game limits, and Study Zone sessions locally on your device. When you sign in with Google, only your email, Firebase user ID, and 9-day Kids Mode trial start timestamp are stored securely in Cloud Firestore over HTTPS. We never upload your watch or browsing history.',
        ),
        _LegalSection(
          '2. Accessibility & Usage Access Scope',
          'Accessibility permissions are used exclusively on-device to identify short-form video players (e.g., YouTube Shorts, Instagram Reels) and restricted games. Usage Access is used to calculate daily screen-time limits.',
        ),
        _LegalSection(
          '3. Banking, UPI & Payment App Immunity',
          'DoomsBlocker strictly ignores banking, UPI, wallet, and authentication apps (including Google Pay, PhonePe, Paytm, and BHIM). No node queries or screen inspections are ever performed inside payment apps.',
        ),
        _LegalSection(
          '4. Account Deletion & Privacy Contact',
          'You can delete your account and cloud trial record anytime from Settings & Trust -> Delete Account & Cloud Data, or by emailing $supportEmail.',
        ),
      ],
    ),
    _LegalDoc(
      title: 'Payment Policy',
      subtitle: 'Free core modes & ₹9/year prepaid Kids Mode billing',
      sections: [
        _LegalSection(
          '1. Free Core Features',
          'Adult Focus Mode (short-form scroll limits and blocked channels) and Library Study Zone (QR check-in/check-out focus sessions) are 100% free with no payment required.',
        ),
        _LegalSection(
          '2. Kids Mode Trial & Annual Prepaid Pass',
          'Kids Mode includes a 9-day free trial for new users. Continued access to Kids Mode after the trial requires an annual prepaid pass of ₹9.00/year (SKU: doomsblocker_kids_annual_9inr) processed securely via Google Play Billing.',
        ),
        _LegalSection(
          '3. Zero Auto-Debit Mandate',
          'The annual prepaid pass is a one-time recharge for 365 days with no recurring AutoPay mandate. When the pass expires, Kids Mode peacefully disables until manually recharged.',
        ),
        _LegalSection(
          '4. Refunds & Billing Support',
          'All purchases, receipts, restores, and refund requests are handled directly through Google Play Billing under Google Play\'s standard refund policy. For billing assistance, contact $supportEmail.',
        ),
      ],
    ),
  ];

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
          'Legal',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          24 + MediaQuery.of(context).padding.bottom,
        ),
        child: Container(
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
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < _docs.length; i++) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  title: Text(
                    _docs[i].title,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    _docs[i].subtitle,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF94A3B8),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _LegalDocumentScreen(doc: _docs[i]),
                      ),
                    );
                  },
                ),
                if (i < _docs.length - 1)
                  const Divider(
                    height: 1,
                    indent: 18,
                    endIndent: 18,
                    color: Color(0xFFF1F5F9),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalDocumentScreen extends StatelessWidget {
  final _LegalDoc doc;
  const _LegalDocumentScreen({required this.doc});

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
        title: Text(
          doc.title,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          18,
          10,
          18,
          28 + MediaQuery.of(context).padding.bottom,
        ),
        itemCount: doc.sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final sec = doc.sections[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sec.heading,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sec.body,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
