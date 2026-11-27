import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/dashboard_data.dart';
import '../services/native_bridge.dart';
import '../services/in_app_update_service.dart';
import '../services/notification_update_service.dart';
import '../widgets/announcement_modal.dart';
import '../services/session_security_service.dart';
import '../widgets/pin_dialog.dart';
import '../widgets/create_pin_dialog.dart';
import 'shorts_settings_screen.dart';
import 'game_limits_screen.dart';
import 'blocked_channels_screen.dart';
import 'kids_mode_screen.dart';
import '../services/subscription_service.dart';
import '../widgets/kids_mode_paywall_dialog.dart';
import 'permissions_guide_screen.dart';
import 'settings_trust_screen.dart';
import 'study_zone_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  DashboardData _data = DashboardData.initial();
  bool _isLoading = true;
  Timer? _refreshTimer;
  Map<String, bool> _permissions = {
    'accessibility': false,
    'overlay': false,
    'usageStats': false,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _loadData(silent: true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await InAppUpdateService.instance.checkForImmediateUpdate(context);
      final unread = await NotificationUpdateService.instance.getUnreadAnnouncement();
      if (unread != null && mounted) {
        await AnnouncementModal.show(
          context,
          title: unread['title'] as String? ?? 'Update Announcement',
          body: unread['body'] as String? ?? '',
          versionTag: unread['versionTag'] as String?,
        );
        await NotificationUpdateService.instance.markAnnouncementAsRead();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    SessionSecurityService.instance.handleLifecycleChange(state);
    if (state == AppLifecycleState.resumed) {
      InAppUpdateService.instance.checkForImmediateUpdate(context);
    }
  }

  String _manufacturer = '';

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);

    final data = await NativeBridge.getDashboardData();
    final perms = await NativeBridge.checkPermissions();
    final mfg = await NativeBridge.getDeviceManufacturer();

    if (mounted) {
      setState(() {
        _data = data;
        _permissions = perms;
        _manufacturer = mfg.toLowerCase();
        _isLoading = false;
      });
    }
  }

  bool get _hasMissingPermissions =>
      !(_permissions['accessibility'] ?? false) ||
      !(_permissions['overlay'] ?? false) ||
      !(_permissions['usageStats'] ?? false);

  bool get _isAggressiveOem =>
      _manufacturer.contains('xiaomi') ||
      _manufacturer.contains('redmi') ||
      _manufacturer.contains('poco') ||
      _manufacturer.contains('samsung') ||
      _manufacturer.contains('vivo') ||
      _manufacturer.contains('oppo') ||
      _manufacturer.contains('realme');

  String _formatSeconds(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _handleEmergencyUnlock() async {
    final pin = await PinDialog.showAndGetPin(
      context,
      title: 'Emergency Unlock',
      description: 'Enter your 4-digit Parent PIN to override the 30-min YouTube lock.',
    );
    if (pin != null) {
      final unlocked = await NativeBridge.emergencyUnlockYouTube(pin);
      if (unlocked) {
        await _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('YouTube unlocked successfully!'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to unlock. Incorrect PIN.'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortsLimitSec = _data.shortsLimitMinutes * 60;
    final shortsProgress =
        (shortsLimitSec > 0) ? (_data.shortsUsedSecondsToday / shortsLimitSec).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // Ambient blurred glow orbs for glassmorphism
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF8B5CF6).withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            top: 120,
            left: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF06B6D4).withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            right: -30,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF3B82F6).withOpacity(0.05),
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Column(
              children: [
                _buildGlassAppBar(),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _loadData(),
                          color: const Color(0xFF06B6D4),
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(18, 8, 18, 16 + MediaQuery.of(context).padding.bottom + 32),
                            children: [
                              if (_hasMissingPermissions) _buildPermissionWarningBanner(),
                              if (_isAggressiveOem) _buildOemOptimizationCard(),

                              if (_data.isStudyZoneActive) ...[
                                _buildActiveStudyZoneBanner(),
                                const SizedBox(height: 14),
                              ],

                              // Hero Circular Ring Timer Card
                              _buildHeroRingCard(),

                              const SizedBox(height: 18),

                              // Library Study Zone Card
                              _buildStudyZoneCard(),

                              const SizedBox(height: 14),

                              // Shorts Screen Time Card
                              _buildShortsMonitorCard(shortsProgress),

                              const SizedBox(height: 14),

                              // Kids Mode Guard Card
                              _buildKidsModeCard(),

                              const SizedBox(height: 22),

                              // Control Panel Header
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 4,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF06B6D4),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'CONTROL PANEL',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Control Grid Tiles
                              _buildControlPanelGrid(),

                              const SizedBox(height: 24),
                            ],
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

  Widget _buildGlassAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF06B6D4).withOpacity(0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DoomsBlocker',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: const Color(0xFF0F172A),
                      letterSpacing: 0.3,
                    ),
                  ),
                  Text(
                    'Digital Wellbeing',
                    style: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _hasMissingPermissions
                        ? const Color(0xFFF59E0B).withOpacity(0.15)
                        : const Color(0xFF10B981).withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _hasMissingPermissions
                          ? const Color(0xFFF59E0B).withOpacity(0.5)
                          : const Color(0xFF10B981).withOpacity(0.5),
                    ),
                  ),
                  child: Icon(
                    _hasMissingPermissions ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                    color: _hasMissingPermissions ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
                    size: 20,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const PermissionsGuideScreen()))
                      .then((_) => _loadData());
                },
              ),
              IconButton(
                tooltip: 'Settings & Trust',
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.settings_outlined,
                    color: Color(0xFF0F172A),
                    size: 20,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsTrustScreen()),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionWarningBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFB45309), size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Permissions missing. Tap setup to grant Accessibility.',
              style: TextStyle(color: Color(0xFF92400E), fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const PermissionsGuideScreen()))
                  .then((_) => _loadData());
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              backgroundColor: const Color(0xFFF59E0B).withOpacity(0.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('SETUP', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildOemOptimizationCard() {
    final brand = _manufacturer.contains('xiaomi') || _manufacturer.contains('redmi') || _manufacturer.contains('poco')
        ? 'Xiaomi / Redmi'
        : _manufacturer.contains('samsung')
            ? 'Samsung'
            : _manufacturer.contains('vivo')
                ? 'Vivo'
                : 'Background';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: Color(0xFF38BDF8), size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$brand Background Setup',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Allow background autostart & uncheck battery saving for 100% reliable lock screens.',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => NativeBridge.openBatteryOptimizationSettings(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              backgroundColor: const Color(0xFF38BDF8).withOpacity(0.15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('ALLOW', style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroRingCard() {
    final isLocked = _data.isYouTubeLocked;
    final totalLockoutSec = _data.shortsLockDurationMinutes * 60;
    final remainingSec = _data.youtubeLockRemainingSeconds;
    final progress = isLocked && totalLockoutSec > 0
        ? (remainingSec / totalLockoutSec).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isLocked ? const Color(0xFFEF4444).withOpacity(0.4) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isLocked
                ? const Color(0xFFEF4444).withOpacity(0.08)
                : Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Status Pill Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isLocked
                  ? const Color(0xFFFEE2E2)
                  : const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isLocked
                    ? const Color(0xFFF87171)
                    : const Color(0xFF4ADE80),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLocked ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                    boxShadow: [
                      BoxShadow(
                        color: isLocked ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isLocked ? 'LOCKDOWN ACTIVE' : 'PROTECTION ACTIVE',
                  style: TextStyle(
                    color: isLocked ? const Color(0xFF991B1B) : const Color(0xFF166534),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Glowing Circular Ring Timer
          SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(190, 190),
                  painter: RadialRingPainter(
                    progress: progress,
                    startColor: isLocked ? const Color(0xFFEF4444) : const Color(0xFF06B6D4),
                    endColor: isLocked ? const Color(0xFFA855F7) : const Color(0xFF8B5CF6),
                    trackColor: const Color(0xFFF1F5F9),
                    strokeWidth: 9.0,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLocked) ...[
                      Text(
                        _formatSeconds(remainingSec),
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Locked for ${_data.shortsLockDurationMinutes} min',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ] else ...[
                      const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF10B981), size: 40),
                      const SizedBox(height: 6),
                      const Text(
                        'UNLOCKED',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Text(
                        'YouTube is available',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Override / Unlock Capsule Button
          if (isLocked)
            ElevatedButton.icon(
              onPressed: _handleEmergencyUnlock,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981).withOpacity(0.2),
                foregroundColor: const Color(0xFF6EE7B7),
                elevation: 0,
                side: BorderSide(color: const Color(0xFF10B981).withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: const Text(
                'Override with PIN',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShortsMonitorCard(double progress) {
    final usedSec = _data.shortsUsedSecondsToday;
    final limitSec = _data.shortsLimitMinutes * 60;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFEF4444), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Shorts Screen Time',
                    style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ],
              ),
              Text(
                '${_formatSeconds(usedSec)} / ${_formatSeconds(limitSec)}',
                style: const TextStyle(
                  color: Color(0xFF38BDF8),
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Gradient Progress Bar
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(5),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = constraints.maxWidth * progress;
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: barWidth,
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF06B6D4), Color(0xFFA855F7)],
                      ),
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF06B6D4).withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Rule: After ${_data.shortsLimitMinutes} min of Shorts, auto-locks for ${_data.shortsLockDurationMinutes} min.',
            style: TextStyle(color: const Color(0xFF64748B), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildKidsModeCard() {
    final enabled = _data.isKidsModeEnabled;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          final ok = await SessionSecurityService.instance.authenticate(
            context,
            reason: 'Enter PIN to view Kids Mode Rules & Settings.',
          );
          if (!ok || !context.mounted) return;
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const KidsModeScreen()))
              .then((_) => _loadData());
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: enabled ? const Color(0xFF10B981).withOpacity(0.4) : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: enabled
                            ? const Color(0xFF10B981).withOpacity(0.2)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.child_care_rounded,
                        color: enabled ? const Color(0xFF10B981) : const Color(0xFF64748B),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Parental Controls',
                                style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF06B6D4).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.3)),
                                ),
                                child: const Text(
                                  'Kids Mode',
                                  style: TextStyle(color: Color(0xFF0284C7), fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            enabled
                                ? 'Active: YouTube & games strictly locked • Tap for rules'
                                : 'Disabled: Regular personal limits active • Tap for rules',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: enabled,
                activeColor: const Color(0xFF10B981),
                activeTrackColor: const Color(0xFF10B981).withOpacity(0.4),
                onChanged: (val) async {
                  if (val) {
                    if (!SubscriptionService().canAccessKidsMode) {
                      final purchased = await KidsModePaywallDialog.show(context);
                      if (purchased != true && !SubscriptionService().canAccessKidsMode) {
                        return;
                      }
                    }
                  }

                  final ok = await SessionSecurityService.instance.authenticate(
                    context,
                    reason: val
                        ? 'Enter PIN to activate Kids Mode.'
                        : 'Enter PIN to disable Kids Mode.',
                  );
                  if (!ok) return;

                  await NativeBridge.setKidsMode(enabled: val);
                  _loadData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleChangePin() async {
    final pinSet = await NativeBridge.isPinSet();
    if (pinSet) {
      final pinOk = await PinDialog.show(
        context,
        title: 'Verify Current PIN',
        description: 'Enter your current 4-digit PIN before setting a new one.',
      );
      if (!pinOk) return;
    }

    if (!mounted) return;

    final created = await CreatePinDialog.show(context, isUpdating: pinSet);
    if (created && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Parent PIN updated successfully!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      _loadData();
    }
  }

  Widget _buildControlPanelGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildGridTile(
                icon: Icons.hourglass_top_rounded,
                iconColor: const Color(0xFF06B6D4),
                title: 'Shorts Rules',
                subtitle: '${_data.shortsLimitMinutes}m limit',
                onTap: () async {
                  final ok = await SessionSecurityService.instance.authenticate(
                    context,
                    reason: 'Enter PIN to modify Shorts Doomscrolling Rules.',
                  );
                  if (!ok || !context.mounted) return;
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ShortsSettingsScreen()))
                      .then((_) => _loadData());
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGridTile(
                icon: Icons.block_flipped,
                iconColor: const Color(0xFFF43F5E),
                title: 'Blocked Channels',
                subtitle: '${_data.blockedChannelsCount} restricted',
                onTap: () async {
                  final ok = await SessionSecurityService.instance.authenticate(
                    context,
                    reason: 'Enter PIN to manage Blocked Channels.',
                  );
                  if (!ok || !context.mounted) return;
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const BlockedChannelsScreen()))
                      .then((_) => _loadData());
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildGridTile(
                icon: Icons.sports_esports_rounded,
                iconColor: const Color(0xFF8B5CF6),
                title: 'App Limits',
                subtitle: '${_data.restrictedAppsCount} games',
                onTap: () async {
                  final ok = await SessionSecurityService.instance.authenticate(
                    context,
                    reason: 'Enter PIN to manage App & Game Limits.',
                  );
                  if (!ok || !context.mounted) return;
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const GameLimitsScreen()))
                      .then((_) => _loadData());
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGridTile(
                icon: Icons.lock_rounded,
                iconColor: const Color(0xFF10B981),
                title: 'Security PIN',
                subtitle: _data.isPinSet ? 'Parent PIN Set (Tap to Reset)' : 'Set PIN Now',
                onTap: _handleChangePin,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGridTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: const Color(0xFF64748B),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveStudyZoneBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shield, color: Color(0xFF10B981), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Library Focus Active',
                  style: TextStyle(color: Color(0xFF047857), fontSize: 13, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_formatSeconds(_data.studyZoneRemainingSeconds)} left · PIN disabled',
                  style: const TextStyle(color: Color(0xFF065F46), fontSize: 11),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const StudyZoneScreen()))
                  .then((_) => _loadData());
            },
            child: const Text('View Goal', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyZoneCard() {
    final active = _data.isStudyZoneActive;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const StudyZoneScreen()))
              .then((_) => _loadData());
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? const Color(0xFF10B981).withOpacity(0.5)
                  : const Color(0xFFE2E8F0),
              width: active ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (active ? const Color(0xFF10B981) : const Color(0xFF06B6D4)).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.local_library_rounded,
                  color: active ? const Color(0xFF10B981) : const Color(0xFF06B6D4),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Library Study Zone',
                          style: TextStyle(
                            color: const Color(0xFF0F172A),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ACTIVE',
                              style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      active
                          ? '${_data.studyZoneName} · ${_formatSeconds(_data.studyZoneRemainingSeconds)} remaining'
                          : 'PIN-Free QR Goal Lock for Students',
                      style: TextStyle(
                        color: active ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF94A3B8), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class RadialRingPainter extends CustomPainter {
  final double progress;
  final Color startColor;
  final Color endColor;
  final Color trackColor;
  final double strokeWidth;

  RadialRingPainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
    required this.trackColor,
    this.strokeWidth = 9.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Glowing arc
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: 3 * math.pi / 2,
      colors: [startColor, endColor],
    );

    final glowPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 2);
    canvas.translate(-center.dx, -center.dy);

    canvas.drawArc(
      rect,
      0,
      sweepAngle,
      false,
      glowPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RadialRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}
