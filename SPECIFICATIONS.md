# DoomsBlocker — System Specifications & Invariants

This document serves as the **Single Source of Truth (SSOT)** for DoomsBlocker. Any future feature addition or code modification must comply with these specifications and pass the Automated Spec Driver.

---

## 1. Core Operating Modes

### 1.1 Mode A: Adult Focus Mode
* **Goal**: Stop doomscrolling on short-form feeds without blocking educational long-form videos or productive communication.
* **Unified Short-Form Pool (YouTube Shorts & Instagram)**:
  * **Short-Form Tracking**: Time spent inside YouTube Shorts or active inside Instagram (including home feed reels and the clips viewer) increments the shared `shortsUsedSecondsToday` pool.
  * **YouTube Shorts Scope**:
    1. **Fullscreen Shorts Player**: Opened from bottom Shorts tab, tapped from Home feed shelf, search, or external links.
    2. **Home Feed Shorts Shelf**: Actively playing or scrolling through vertical Short cards in the Home feed carousel.
  * **YouTube Long-Form Exemption (Invariant 2)**: Long-form YouTube videos (lectures, tutorials, news, podcasts, `watch_player`) and non-Shorts Home Feed browsing (16:9 regular video posts and feed overviews) are **100% permitted** and immediately pause the scroll timer without requiring an app restart.
  * **Dynamic Threshold**: Shared limit is read dynamically from `prefs.shortsLimitMinutes * 60` (Default: 5 min).
  * **Lock Action**: When `usedSec >= limitSec` (whether in fullscreen Shorts or on the Home feed Shorts shelf) or during active lockout window (`shortsLockDurationMinutes`):
    1. Immediately pause media audio and request transient audio focus.
    2. In YouTube: Vertical short-form player is ejected/blocked, preserving educational long-form playback.
    3. In Instagram: The entire Instagram application is locked to prevent home-feed reels doomscrolling.
    4. Display `OverlayLockActivity` with `REASON_SHORTS_LIMIT` for a smooth 5-second countdown popup.
    5. Auto-dismiss to Phone Home Screen upon countdown expiry.
  * **Blocked Channels (Soft Search Immunity Invariant)**: Channels listed in `prefs.blockedChannels` are strictly blocked ONLY when a video from that channel is actively playing (opened on the video watch screen or fullscreen Shorts) using case-insensitive matching across channel handles (e.g. `@Firstpost`), avatars, and video metadata. Typing in the search bar (`search_edit_text`), viewing search suggestions, and scrolling through search results or feed recommendation lists are **100% immune** from lock action. As soon as a blocked channel video opens and starts playing, it immediately pauses media and displays `OverlayLockActivity.REASON_CHANNEL_BLOCKED` for a 5-second countdown popup before returning to Home.
  * **Cooldown Expiration & Scroll Time Reset Invariant**:
    * When the configured cooldown lockout window finishes (`System.currentTimeMillis() >= youtubeLockUntilTimestamp`), the lockout timestamp is cleared and `shortsUsedSecondsToday` automatically resets to 0.
    * The user receives a fresh scroll time allowance for their new session without re-triggering the lockout.
    * The persistent notification immediately transitions to the unlocked status icon (`ic_notification_unlocked`) and resets its progress bar to `00:00 / <limit>`.
  * **Kids Mode Disabled**: PIN is not required for normal usage; parent PIN is strictly for Kids Mode overrides.

### 1.2 Mode B: Kids Mode Protection (Formerly Nephew Guard Mode)
* **Goal**: Strict child screen-time limiter and brain-rot shield for YouTube, Games, and Social Media.
* **Invariants**:
  * **Zero-Tolerance Short-Form Lockout (0s Allowance)**:
    * YouTube Shorts, Instagram Reels, Snapchat Spotlight, TikTok, Moj, Josh, and ShareChat are **100% prohibited (0 seconds tolerance)**.
    * The instant a child taps into Shorts or Reels, media is destroyed and `OverlayLockActivity` displays `REASON_KIDS_SHORTS_BLOCKED` ("Shorts & Reels Blocked in Kids Mode to protect attention span") with a smooth 5-second auto-dismiss to the Home screen.
  * **Long-Form Educational YouTube Allowance**:
    * Long-form YouTube videos (lectures, tutorials, cartoons, educational documentaries) are **allowed** up to the parent's configured limit (`prefs.shortsLimitMinutes * 60` seconds, e.g. 20 min).
    * Only active long-form viewing increments the usage counter.
  * **30-Minute Cooldown Lockout**:
    * When the long-form YouTube limit is reached, YouTube is completely locked for a **30-minute cooldown period** (`prefs.youtubeLockUntilTimestamp = now + 30 * 60 * 1000L`).
    * When the 30-minute cooldown expires, `youtubeLockUntilTimestamp` is cleared and `shortsUsedSecondsToday` automatically resets to 0, granting a fresh session.
    * Parents can override the cooldown at any time using their 4-digit Parent PIN.
  * **Social Media & Pure Short-Form 24/7 Complete Lockdown**:
    * Pure social networks and short-form video clones (Instagram, Snapchat, Facebook, TikTok, Twitter/X, Reddit, ShareChat `in.mohalla.sharechat`, Moj `in.mohalla.video`, Josh `com.eterno.shortvideos`) are **completely blocked 24/7 (0-second tolerance)** in Kids Mode. Children under 13 cannot access short feeds. Media is immediately destroyed and `OverlayLockActivity` displays `REASON_KIDS_SHORTS_BLOCKED` or `REASON_KIDS_SOCIAL_BLOCKED` with an auto-dismiss to Home.
  * **Selected Games Daily Limit**:
    * Measures total active screen time across all marked games (`prefs.gameLimitMinutes * 60` seconds).
    * When limit is reached, displays `REASON_GAME_LIMIT` for a smooth 5-second countdown before auto-dismissing to Home.
  * **PIN Protection**:
    * 4-digit Parent PIN (default: `1234`) is required to toggle Kids Mode, change limits, or perform emergency unlocks. Dual recovery via device biometrics (fingerprint/pattern) and Google 1-Tap authentication.

---

## 2. Library Study Zone (PIN-Free Physical QR Goal Lock)

### 2.1 State Machine Specification

```text
       [ State: IDLE / NOT CHECKED IN ]
              |                  |
   Scan Entrance QR        Scan Exit QR
              |                  |
              v                  v
     [ Goal Picker Modal ]   [ Warning: Not Checked In ]
              |              (Directs to scan Entrance)
     Select Duration & Lock
              |
              v
       [ State: ACTIVE STUDY SESSION ]
              |                  |
   Scan Entrance QR        Scan Exit QR
              |                  |
              v                  v
     [ Info: Already Active ] [ Confirm Exit Modal ]
     (Directs to scan Exit)      |
                              Confirm
                                 |
                                 v
                     [ State: IDLE / UNLOCKED ]
```

### 2.2 Study Zone Invariants
1. **Short-Form Content**: 100% blocked immediately. Opening YouTube Shorts displays the 5-second Study Zone countdown lock overlay.
2. **Social Media & Gaming**:
   * Instagram (`com.instagram.android`), Snapchat, TikTok, Facebook, Twitter/X, Reddit, and all marked games are **blocked immediately** upon opening.
   * Lock overlay displays: Library name, remaining study timer, and notice that distractions are locked.
3. **Educational YouTube Videos**: Long-form videos (news, current affairs, lectures) are **100% permitted** during Study Zone.
4. **PIN Bypass Immunity**: The Personal PIN override is completely disabled during an active Study Zone session. Focus can only be released by:
   * Natural expiration of the study timer (`studyZoneRemainingSeconds <= 0`).
   * Scanning the physical Desk Exit QR poster (`DOOMSBLOCKER_STUDY:OUT:<zoneName>`).
5. **Study Durations**:
   * Presets: 30m, 45m, 1h, 2h, 3h, 4h, 6h, 8h, 10h, 12h.
   * Slider: 15m to 12 Hours (15-minute increments).
   * Custom Time Input: Type any exact hours and minutes up to 24 Hours (e.g., 10h 30m).
6. **Permanent Physical QR Poster Guarantee (Forward-Compatibility Invariant)**:
   * Physical posters printed and pasted at the reception desk (`DOOMSBLOCKER_STUDY:IN:<zoneName>` and `DOOMSBLOCKER_STUDY:OUT:<zoneName>`) are **Permanent and Immutable**.
   * Library managers print the 2 posters **once**. The posters will continue to scan and function identically across all future Google Play Store updates of DoomsBlocker without ever requiring re-printing or poster replacement.
   * Scanner parsers must permanently guarantee whitespace trimming, protocol case-insensitivity, and robust zone name extraction.

---

## 3. Native Accessibility & Background Tracking Specifications

### 3.1 Package Event Filtering
* **Protected System Packages**: `com.android.systemui`, `com.google.android.inputmethod.latin` (keyboards), volume sliders, and notification shades must **never** overwrite `activePackage` or reset `isInsideShorts`.
* **Foreground Verification**: The 1-second background ticker directly verifies `rootInActiveWindow?.packageName` to prevent false exits.

### 3.2 Overlay Lock Screen & Dismissal Dynamics
* **Initial Debounce**: Debounce lock screen triggers by 2.5 seconds to prevent rapid duplicate activity calls.
* **Back-Press Immunity**: `OverlayLockActivity.onBackPressed()` ignores back presses during the first 1.5 seconds after creation to absorb any trailing accessibility back actions and guarantee the 5-second countdown popup is smoothly visible.
* **Auto-Dismiss**: Countdown counts down `5s -> 4s -> 3s -> 2s -> 1s` and redirects to the phone's Home Screen via `Intent.CATEGORY_HOME`.

### 3.3 Multi-Brand OEM Compatibility & WindowManager Overlay Invariant
* **Multi-Brand Immunity (Xiaomi, Samsung, Vivo, Oppo, Realme)**: OEM skins restrict background activity launches (`startActivity`) from accessibility and foreground services.
* **Direct WindowManager Overlay**: When "Display over other apps" is granted, the 5-second countdown lock view is rendered directly via `WindowManager` (`TYPE_APPLICATION_OVERLAY`). This guarantees the smooth countdown popup displays reliably on 100% of Android devices without being blocked by Xiaomi/MIUI "Display pop-up windows while running in the background" restrictions.
* **OEM Setup Guidance**: Provide a 1-tap battery and autostart optimization helper card in the UI on devices from aggressive OEM manufacturers (Xiaomi, Samsung, Vivo, Oppo) to prevent background services from being terminated by OEM task killers.

---

## 4. UI Design & Scanner Standards
* **Camera Viewfinder**: Must use hardware-accelerated `CustomPainter` with `PathOperation.difference` to ensure a 100% clear transparent cutout window. Never use GPU blend-mode masks that glitch to solid red.
* **All Numbers Dynamic**: Every time rule, limit, and duration must be read from `SharedPreferences` / `NativeBridge`. Zero hardcoding.

---

## 5. Security Architecture (Google Pay-Style Session Authentication)

### 5.1 First-Time Setup & Onboarding Guard Invariant
* **Mandatory Setup Guard**: Upon app launch, if no PIN is configured (`isPinSet == false`) OR any of the 3 essential permissions (`accessibility`, `overlay`, `usageStats`) is missing, the app directs to a dedicated `OnboardingSetupScreen`.
* **Upfront PIN Creation**: The user must create and confirm their 4-digit Parent/Emergency PIN first so they can never be trapped in a lock window without a known PIN.
* **Live Permission Verification**: The 3 essential permissions (Accessibility Service, Display Over Other Apps, Usage Access) are displayed with live status checkmarks and 1-tap grant buttons.
* **Dashboard Gateway**: The "CONTINUE TO DASHBOARD" button is strictly unlocked only when the PIN is set and all 3 essential permissions are granted. Once configured, subsequent app launches proceed directly to the Dashboard.

### 5.2 Google Pay-Style Session Lifecycle
* **Single Unlock Per Session**: Once the user unlocks any protected section, the entire Control Panel stays authenticated in memory. Users can freely move between Shorts Rules, Blocked Channels, and App Limits without repetitive PIN prompts.
* **1-Minute Background Relock**:
  * When the app is in the foreground, the session remains active.
  * When the app moves to background (`paused` / `inactive`), the exit timestamp is recorded.
  * If the app is resumed after $\ge 60$ seconds, the session immediately relocks.
  * Explicit app termination or task swipe immediately invalidates the session.

### 5.3 Library Study Zone PIN-Free Exemption Invariant
* **Student Ergonomics**: The Library Study Zone is an educational productivity tool for students.
* **Absolute Exemption**: QR scanning, checking into a library, picking a focus goal, viewing active study timers, and scanning the Exit poster must **never** prompt for a PIN.

---

## 6. Future Platform Roadmap (v1.1.0 & v2.0 Architecture)

### 6.1 Multi-App Short-Form Selection (v1.1.0 Competitor Parity Specification)
* **Scope Selector**: Users can choose which short-form platforms contribute to their unified doomscrolling pool:
  * YouTube Shorts (Smart section tracking, long-form educational exemption)
  * Instagram Reels (Clips viewer and home-feed reels)
  * Snapchat (Spotlight feed vs chat)
  * Facebook (Facebook Reels vs feed posts)
  * Moj / Josh / ShareChat (Full-app lock for pure short-video clones)
* **Unified Screen-Time Pool**: All checked platforms share the same dynamic limit (e.g. 10 minutes total across all platforms) and enter the shared cooldown window together.
* **Hybrid Ejection Engine**: Pure short-video apps (Moj, Josh) lock the entire app, while multi-purpose platforms (Snapchat, Facebook) selectively block the vertical video player, preserving direct messages and communication.

### 6.2 Optional Cloud Backup & Cross-Device Sync (v2.0)
* **Launch Stance**: Version 1.0 launches as a 100% offline, zero-data-collection application to ensure instant Google Play review approval and frictionless student/user adoption.
* **v2.0 Authentication Provider**: Google 1-Tap Sign-In (native Android credential manager). Zero SMS gateway bills and instant 1-tap setup.
* **Opt-In Architecture**: 
  * The app remains completely usable without an account.
  * Users may optionally link their Google account from Settings to backup study streaks, restore blocked channel lists, and sync rules when switching phones.

### 6.3 Dual Hour/Minute Scroll Wheel Duration Pickers (Ergonomic Invariant)
* **Zero Mental Math**: In place of single-field minutes text inputs, custom durations across the entire application (Shorts Scroll Limit, Lockout Cooldown Duration, Game Session Limits, and Study Zone Goals) use dual Cupertino scroll wheels:
  * **Hours Wheel**: 0 to max hours (44px item extent, native magnifier).
  * **Minutes Wheel**: 0 to 59 minutes.
  * **Live Duration Preview**: Displays formatted string e.g. `2 hr 30 min (150 min)` dynamically.
  * **Quick Preset Chips**: Provides immediate 1-tap presets (e.g. 15m, 30m, 1h, 2h, 4h).
* **Kids Mode Card Navigation & Rules Invariant**:
  * On Dashboard, tapping anywhere on the Kids Mode card (or its `Rules >` badge) opens the dedicated `KidsModeScreen`.
  * `KidsModeScreen` presents detailed explanations for each rule (YouTube limits, selected games daily limits, restricted channels blocked, parent PIN protection) and includes 1-tap configuration shortcuts.
  * The quick switch toggle on the right continues to support 1-tap toggle protected by PIN authentication.





---

## 7. Kids Mode 9-Day Trial, Contextual Google Login & ₹9/Year Subscription (Phase C)

### 7.1 Zero-Friction Adult Mode & Study Zone Immunity Invariant
* **General Users & Students**: Users utilizing Adult Focus Mode (YouTube Shorts limiter) and Library Study Zone **never see a login prompt, account creation, or paywall**. The app is 100% free forever for exam focus and general doomscrolling protection.
* **Contextual Authentication**: Google 1-Tap Sign-In is required **only** on Day 10+ when parents choose to subscribe to Kids Mode protection.

### 7.2 9-Day Free Trial Window Invariant
* **Unrestricted Trial**: Every installation begins with a 9-day unrestricted free trial of Kids Mode starting from `kidsModeFirstInstalledAt`.
* **Calculation**: `trialDaysRemaining = clamp(9 - floor((now - installedAt) / (1000 * 60 * 60 * 24)), 0, 9)`.
* **Trial Active State**: Kids Mode can be toggled and configured freely while `trialDaysRemaining > 0`.
* **Trial Expiration**: Once `trialDaysRemaining == 0` (Day 10+), attempting to toggle Kids Mode ON triggers the contextual Paywall bottom sheet.

### 7.3 Google Play Billing & ₹9/Year Subscription Invariant
* **SKU**: `doomsblocker_kids_annual_9inr` (₹9.00 INR per year).
* **Payment Methods**: Google Play Billing natively supports Google Pay (GPay), PhonePe, Paytm, BHIM UPI, Net Banking, Debit/Credit Cards (RuPay, Visa, MasterCard), and Google Play balance.
* **Merchant Account Payout**: All net revenue (85% after Google's 15% platform fee) is automatically deposited into the developer's registered Indian bank account via Google Play Console Merchant Profile.
* **Cross-Device Restore**: Parents can reinstall or change phones and restore their active subscription in 1 tap via `InAppPurchase.restorePurchases()`.

### 7.4 Production-Ready Kids Mode & Developer Simulation Suite Invariant
* **Production User Interface**: The developer simulation panel is removed from `KidsModeScreen` for production end-users. Real users only see the clean active subscription status banner ("⭐ Active Annual Subscriber" or "🎁 Free Trial Active: X days remaining") and the contextual ₹9/year paywall on expiration.
* **Underlying Test Methods Retained**: Helper methods in `SubscriptionService` (`simulateDay10Expiry()`, `simulateMockPurchase()`, `resetTrialToDay1()`) remain permanently accessible for automated regression suites (`test/spec_driver_test.dart`).

---

## 8. Theme & Security UI Invariants

### 8.1 Silver-White Light Theme Constitution
* **Background Surface**: App-wide background is styled in crisp Silver-White (`#F8FAFC` / `#F1F5F9`).
* **Card & Glassmorphism Surfaces**: Elevated cards use pure white (`#FFFFFF`) with subtle silver borders (`#E2E8F0`) and soft ambient shadows (`BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4))`).
* **High-Contrast Dark Slate Typography**:
  * Primary titles, headers, and metrics use deep Slate-900 (`#0F172A`).
  * Subtitles, descriptions, and labels use readable Slate-500 (`#64748B`).
* **System UI Overlay**: Status bar and navigation bar icons enforce `Brightness.dark` for crystal-clear readability against the light background.
* **Preserved Vibrant Accents**: All functional accent colors (Cyan `#06B6D4`, Emerald `#10B981`, Amber `#F59E0B`, Crimson `#EF4444`, Blue `#3B82F6`, Purple `#8B5CF6`) remain 100% vibrant and recognizable.

### 8.2 Security PIN Setup vs. Reset Semantic Invariant
* **First-Time PIN Creation**: Displayed during onboarding or when no PIN exists (`isUpdating = false`). Dialog title is `"Create Security PIN"`, and confirmation title is `"Confirm Security PIN"`.
* **PIN Updating / Resetting**: Triggered from Dashboard, Kids Mode screen, or biometric recovery (`isUpdating = true`). Dialog title strictly displays `"Set New Security PIN"`, and confirmation title strictly displays `"Confirm New Security PIN"` with subtitle `"Choose a new 4-digit PIN to protect your settings, channel blocks, and app limits."`
* **Dashboard Subtitle**: When a PIN is set, the tile subtitle displays `"Parent PIN Set (Tap to Reset)"` so parents clearly know they can update it anytime.

---

## 9. Onboarding, Notification 1-Tap & Sideloaded Restricted Setting Invariants

### 9.1 Android 13+ 1-Tap Runtime Notification Permission
* **Native Dialog Integration**: On Android 13+ (API 33+), the app invokes `requestPermissions` for `android.permission.POST_NOTIFICATIONS` via a dedicated `NativeBridge.requestNotificationPermission()` channel. This triggers the native system permission dialog in 1 tap directly inside the onboarding flow.
* **Non-Blocking Graceful Degradation**: Notification permission is strongly encouraged to ensure real-time countdown updates and foreground stability, but onboarding does not hard-block dashboard access if a user declines it.

### 9.2 Android 13/14/15 Sideloaded "Restricted Setting" Resolution
* **Root Cause**: Android 13+ automatically disables Accessibility Service toggles ("Restricted setting - For your security, this setting is currently unavailable") exclusively for APKs installed outside the Google Play Store (sideloaded / untrusted installer).
* **Play Store Exemption**: APKs downloaded directly from the Google Play Store are cryptographically certified by the Play package installer and **never** trigger the "Restricted Setting" grey-out.
* **1-Tap Direct Shortcut**: Both `OnboardingSetupScreen` and `PermissionsGuideScreen` provide an actionable `[Open App Info (Allow Restricted Settings)]` button executing `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` with `package:$packageName`. This takes the user straight to DoomsBlocker's App Info page where they can tap the top 3 dots $
ightarrow$ "Allow restricted settings" without manual searching.
* **Illustrated Step-by-Step OEM Guide**: An interactive bottom sheet modal (`AccessibilityGuideDialog`) displays clear visual step pills (`Settings → Downloaded Apps → DoomsBlocker → Turn ON`) customized by manufacturer tabs (**Samsung**, **Xiaomi / Redmi / Poco**, **Vivo / Oppo / Realme**, and **Other / Stock Android**).
* **Shortcut Toggle Prevention Invariant**: All guide instructions explicitly instruct users to leave the accessibility "Shortcut" switch **OFF**, preventing the Android floating human accessibility button from cluttering the user's screen.

---

## 10. Play Console Target Audience & Paywall Disclosures Compliance

### 10.1 18+ Parental Classification (COPPA & Families Policy Exemption)
* **Target Audience Declaration**: In the Google Play Console, target age is declared strictly as **18 and over (Adults/Parents)** with "Could your app appeal to children?" set to **No**.
* **Parental Control Framing**: The gated feature is framed as a "Parental Control Tool for Parents" ("Parental Controls (Kids Mode)") rather than an app designed for child use. This avoids Families Policy bans on standard Google OAuth and analytics SDKs.
* **Reviewer Instructions**: Clear Play Console test credentials and instructions are provided for reviewers: core digital wellbeing features are open without login; Kids Mode trial is reviewable via Google test accounts.

### 10.2 Mandatory Play Store Paywall Disclosures
* **Exact Subscription SKU & Name**: The purchase sheet clearly presents `"Kids Mode Annual Subscription"` / `"Kids Mode 1-Year Pass"`.
* **Explicit Trial & Renewal Terms**: State `"9-day free trial, then ₹9.00 / 1-Year Pass (or localized $9.00/year)"`.
* **24-Hour Cancellation Disclosure**: Displays explicit terms: *"Cancel anytime in Google Play Subscriptions at least 24 hours before the trial ends or renewal date to avoid being charged."*

---

## 11. Prepaid Recharge Model (No AutoPay), Expiry Alerts & Lock Architecture

### 11.1 100% Prepaid Recharge Model (No Auto-Debit Mandate)
* **Prepaid Base Plan**: To maximize consumer trust in India and eliminate fears of unexpected bank deductions, the subscription is configured in Google Play Console as a **Prepaid Plan** (`kids_mode_annual_prepaid` / `doomsblocker_kids_annual_prepaid`).
* **One-Time UPI Payment**: Users pay once (₹9.00 for 365 days) using Google Pay, PhonePe, Paytm, BHIM UPI, Net Banking, or Debit/Credit Cards. Zero recurring AutoPay mandate is created.
* **Peaceful Expiration**: When the 365 days elapse, the pass expires peacefully without touching the user's bank account. Kids Mode simply disables itself and returns to Adult Focus Mode until manually recharged.

### 11.2 48h & 24h Expiry Push Notifications
* **Pre-Expiry Reminders**: Background checks track `prepaidHoursRemaining`. When a pass has $\le 48	ext{h}$ and $\le 24	ext{h}$ remaining, local high-priority notifications are dispatched:
  * Title: *"Parental Controls Plan Expiring Soon"*
  * Body: *"Your 1-Year Parental Controls pass expires tomorrow. Tap to recharge for ₹9 with zero auto-debit."*
* **1-Tap Recharge Deep Link**: Tapping the notification opens DoomsBlocker directly into the Kids Mode screen with the recharge paywall sheet ready.

### 11.3 5-Second Popup & PIN Scope Invariant
* **Dopamine-Break Popups**: On rapid dopamine break triggers (`REASON_SHORTS_LIMIT`, `REASON_KIDS_SHORTS_BLOCKED`, `REASON_KIDS_SOCIAL_BLOCKED`, `REASON_CHANNEL_BLOCKED`, `REASON_STUDY_ZONE`, and WindowManager overlay), the PIN override section is strictly hidden (`pinSection.visibility = View.GONE`).
* **Guaranteed Auto-Home**: Popups strictly count down `5s -> 4s -> 3s -> 2s -> 1s -> 0s` and automatically redirect to the phone's Home Screen (`CATEGORY_HOME`) with a 1.5-second back-press immunity guard.
* **Parent PIN Scope**: PIN authentication is strictly reserved for:
  1. Accessing and editing app settings, channel lists, and limits inside DoomsBlocker.
  2. Disabling Kids Mode from the Dashboard or Kids Mode screen.
  3. Parent emergency cooldown override (`REASON_YOUTUBE_LOCKED` / `REASON_GAME_LIMIT`).
---

## 12. 5-Second Popup PIN Unlock, Auto-Pause, Resume Target App & Silver Theme Invariants

### 12.1 5-Second Popup PIN Availability for Rapid Dopamine Locks
* **Scoped PIN Visibility**: On rapid dopamine break popups (`REASON_SHORTS_LIMIT`, `REASON_GAME_LIMIT`, `REASON_CHANNEL_BLOCKED`, `REASON_KIDS_SHORTS_BLOCKED`, `REASON_KIDS_SOCIAL_BLOCKED`, `REASON_YOUTUBE_LOCKED`), the PIN unlock button (`"Unlock with Security PIN"`) is visible and accessible.
* **Study Zone Cheat-Proof Invariant**: For `REASON_STUDY_ZONE`, the PIN section is **strictly hidden** (`pinSection.visibility = View.GONE`). Library sessions can only be released via countdown expiration (00:00:00) or scanning the physical Exit QR poster.

### 12.2 Countdown Timer Auto-Pause on PIN Interaction
* **No-Rush Freeze**: Tapping "Unlock with Security PIN" or focusing the PIN input immediately cancels/pauses the 5-second countdown timer.
* The timer badge switches from counting down to a prominent `"PAUSED"` / `"PIN UNLOCK ACTIVE"` status badge, giving the user ample time to enter their 4-digit security PIN without being evicted to the home screen.

### 12.3 Targeted App Resume upon Valid PIN Verification
* Entering the correct 4-digit PIN clears the active lockout in SharedPreferences and immediately resumes the specific locked target app (e.g., Instagram, YouTube, Roblox) via `packageManager.getLaunchIntentForPackage(targetPackage)` instead of redirecting the user to the device home screen.

### 12.4 Real-Time Study Zone Background Notification Ticker
* While a Study Zone session is active, the foreground service notification dynamically updates every second.
* **Notification Content**:
  * Title: `"📚 Study Zone: [Library Name] • [HH:mm:ss]"` (or `[mm:ss]` when hours == 0).
  * Text: Displays remaining focus time alongside active distraction lockdown details.

### 12.5 Silver-White Theme Consistency
* **Scaffold & Surfaces**: Converted from dark navy (`#080D1A`/`#131B2E`) to Silver-White (`#F8FAFC`) with pure white (`#FFFFFF`) cards and Slate-200 (`#E2E8F0`) borders.
* **Text Contrast**: All titles, subtitles, and input fields use dark slate (`#0F172A`/`#334155`/`#64748B`) to guarantee WCAG AA contrast.
* **Unified Screens**: `study_zone_screen.dart`, `game_limits_screen.dart`, `blocked_channels_screen.dart`, and `activity_overlay_lock.xml` are 100% harmonized.
---

## 13. Banking, UPI & Payment Application Immunity & Sideloading Mitigation

### 13.1 Strict Zero-Touch Banking & Payment Immunity
* **Immediate Early-Return**: `DoomsAccessibilityService.onAccessibilityEvent` enforces immediate return whenever `pkgName` matches any known UPI, banking, digital wallet, or 2FA authenticator app (Google Pay, PhonePe, Paytm, BHIM, CRED, Navi, SBI YONO, HDFC, ICICI, etc.).
* **Zero View Hierarchy Traversal**: No `rootInActiveWindow` node queries, no text scanning, and no child node traversal is ever executed on payment or banking applications.
* **State Preservation**: Opening a payment application does not overwrite `activePackage` and does not reset or pause non-target background counters.

### 13.2 Google Pay / NPCI Sideloading Anti-Fraud Mitigation
* **Root Cause of Sideloading Warning**: In India, NPCI and Google Pay enforce automated security checks that flag any app holding Accessibility Service if it was installed from an "Unknown Source" (outside the Google Play Store). This protects users against remote-access scam APKs.
* **Play Store Whitelist Resolution**: When DoomsBlocker is installed directly via the Google Play Store (e.g. Closed Testing / Production tracks), `packageManager.getInstallerPackageName() == "com.android.vending"`. Google Play Protect verifies the app's cryptographic signature, and Google Pay does not block transactions.
---

## 14. High-Visibility Emergency Unlock & Clean Play Store Onboarding

### 14.1 High-Visibility Emergency Manual Exit Button in Library Study Zone
* **Dedicated Action Component**: In `lib/screens/study_zone_screen.dart`, the emergency checkout action is styled as an interactive, prominent secondary button (`OutlinedButton.icon`) rather than a faint text button.
* **Visual Specifications**:
  * Width: Full width (`double.infinity`), height: 48.0.
  * Colors: Pure white card background, Slate-300 border (`#CBD5E1`), Slate-700 text (`#334155`).
  * Icon: Amber-600 door icon (`Icons.meeting_room_outlined`).
  * Label: `"Left the library? Emergency Manual Exit"`.

### 14.2 Clean Play Store Accessibility Onboarding
* **Sideload Warning Deprecation**: Because verified builds are distributed via Google Play Store (Closed Testing / Production), the yellow "Restricted setting / Sideloaded APK" warning card is completely removed from `AccessibilityGuideDialog`.
* **Direct Navigation Flow**:
  1. Header with clear purpose disclosure.
  2. Four-step visual sequence pills (`Settings → Downloaded Apps → DoomsBlocker → Turn ON`).
  3. Brand selector tabs (Samsung, Xiaomi/Redmi, Vivo/Oppo, Other) instructing users to tap the bottom button to open Settings directly.
  4. Primary CTA button: `[ Continue to Accessibility Settings ]`.
---

## 15. DEX Optimization & Android 15 Edge-to-Edge Invariants

### 15.1 Play Cloud App Optimisation & Safe DEX Delivery
* **Safe Client Delivery**: ndroid/app/build.gradle enforces minifyEnabled = false and shrinkResources = false for release builds, guaranteeing that Flutter core engine JNI hooks, plugin bindings, and FlutterActivity rendering lifecycles are 100% preserved without launch freezes or white screens.
* **Play App Optimisation Integration**: Leverages Google Play Console's native server-side App Optimisation (Play Console > Advanced settings > App optimisation: turned on), which applies cloud-based Profile-Guided Optimization (PGO) and DEX layout indexing on Google Play servers when delivering split APKs to devices.
* **ProGuard Rules Baseline**: ndroid/app/proguard-rules.pro remains in place to define keep rules for Flutter, billing, and native services for future non-breaking compiler passes.

### 15.2 Android 15 (SDK 35+) Edge-to-Edge Window Compatibility Invariant
* **Stable WindowCompat Inset Handling**: In MainActivity.kt, onCreate() invokes WindowCompat.setDecorFitsSystemWindows(window, false) on standard FlutterActivity, achieving modern Android 15 edge-to-edge rendering without requiring FlutterFragmentActivity or external fragment delegates.
* **Lock Screen Window Insets**: In OverlayLockActivity.kt, WindowCompat.setDecorFitsSystemWindows(window, false) ensures the lock overlay smoothly expands edge-to-edge behind transparent system bars.
* **Content Padding**: All Flutter Dart views use SafeArea and MediaQuery padding to ensure interactive buttons and text are never clipped by the camera cutout or navigation pill.

---

## 16. Universal Browser Parity Shield & Mandatory Independence Invariants

### 16.1 Study Zone & Parents Mode Mandatory Independence Invariant
* **Checkbox Bypass Prevention**: If a user has unchecked YouTube Shorts or Instagram Reels in Adult Focus Mode settings (`prefs.isShortFormMonitored(pkg) == false`), this checkbox is **strictly overridden** whenever `prefs.isStudyZoneActive == true` OR `prefs.isKidsModeEnabled == true`.
* **Zero Configuration**:
  * In **Library Study Zone**: All short-form video (YouTube Shorts, Instagram, Snapchat, Moj, Josh, ShareChat) and social media are 100% blocked instantly with `REASON_STUDY_ZONE`. Educational YouTube long-form content remains 100% permitted (Invariant 2).
  * In **Parents Mode**: All short-form video and social media are 100% blocked with `REASON_KIDS_SHORTS_BLOCKED` and `REASON_KIDS_SOCIAL_BLOCKED`.
  * **Preservation of Parental Long-Form Rules**: Configured daily screen time limits (`shortsLimitMinutes`) for long-form educational videos, cooldown lockouts (`REASON_YOUTUBE_LOCKED`), restricted YouTube channels (`REASON_CHANNEL_BLOCKED`), and game limits (`gameLimitMinutes`) remain 100% active and enforced.

### 16.2 Universal Browser Parity Web Shield
* **Supported Browsers**: The accessibility router monitors all major Android browsers:
  `com.android.chrome`, `com.chrome.beta`, `com.chrome.dev`, `com.sec.android.app.sbrowser`, `com.sec.android.app.sbrowser.beta`, `com.brave.browser`, `com.microsoft.emmx`, `org.mozilla.firefox`, `org.mozilla.firefox_beta`, `com.opera.browser`, `com.opera.mini.native`, `com.opera.gx`, `com.duckduckgo.mobile.android`, `com.mi.globalbrowser`, `com.vivo.browser`, `com.heytap.browser`, `com.coloros.browser`.
* **High-Speed URL/Domain Extraction**: Query browser URL bar view IDs (`url_bar`, `location_bar_edit_text`, `toolbar`) or shallow AST text to detect active domains (`instagram.com`, `facebook.com`, `tiktok.com`, `youtube.com/shorts`, `snapchat.com`, `twitter.com`, `x.com`, `reddit.com`).
* **3-Mode Parity Rules**:
  1. **Library Study Zone**: Social media websites and `youtube.com/shorts` trigger `OverlayLockActivity(REASON_STUDY_ZONE)` and dismiss back.
  2. **Parents Mode**: Social media websites trigger `REASON_KIDS_SOCIAL_BLOCKED`; `youtube.com/shorts` triggers `REASON_KIDS_SHORTS_BLOCKED`.
  3. **Adult Focus Mode**: Time spent on web reels/shorts contributes directly to the daily short-form pool. If the user is in an active cooldown lockout or daily limit is exhausted, web reels/shorts are locked with `REASON_SHORTS_LIMIT`.
* **Study & Research Immunity**: Legitimate educational and productivity websites (Wikipedia, Google Docs, search engines, college portals, PDFs, tech docs) are 100% exempt from blocking and run with zero interference.

---

## 17. Kids Mode Web YouTube Parity & Edge-to-Edge Navigation Padding

### 17.1 Kids Mode Web YouTube Screen Time & Lockout Parity
* **Unified YouTube Screen Time Pool**: When Parents Mode is enabled (`prefs.isKidsModeEnabled == true`), long-form YouTube watching across both the native YouTube application (`com.google.android.youtube`) and all 18 supported web browsers (`youtube.com`, `m.youtube.com`, `youtu.be` without `/shorts/`) contributes to a single shared daily allowance (`prefs.shortsUsedSecondsToday`).
* **Periodic Screen Time Accumulation**: When a browser is in the foreground displaying YouTube long-form, `onPeriodicTick()` accumulates seconds toward `prefs.shortsUsedSecondsToday`.
* **Lockout Enforcement**: Once `shortsUsedSecondsToday >= shortsLimitMinutes * 60` or when a 30-minute cooldown is active (`youtubeLockUntilTimestamp > now`), accessing YouTube on the web in any browser immediately triggers `OverlayLockActivity(REASON_YOUTUBE_LOCKED)`.
* **Educational Content Exemption Intact**: In Adult Focus Mode and Library Study Zone, long-form YouTube videos on web browsers remain 100% permitted (Invariant 2).

### 17.2 Universal Edge-to-Edge Bottom Navigation Insets
* **System 3-Button Navigation Bar Clearance**: On all screens (`ShortsSettingsScreen`, `StudyZoneScreen`, `KidsModeScreen`, `DashboardScreen`, `GameLimitsScreen`, `BlockedChannelsScreen`), scrollable containers (`ListView`, `SingleChildScrollView`) must apply bottom padding of `MediaQuery.of(context).padding.bottom + 32` (or at least 48dp) to ensure action buttons ("Save Rules", study cards, confirmation CTAs) are fully visible above the system navigation bar and never clipped or obscured.
* **Duration Picker Bottom Sheet Insets**: `DurationPickerDialog` bottom padding includes `MediaQuery.of(context).padding.bottom + 16` ensuring confirm CTAs float comfortably above the Android navigation bar.

### 17.3 Custom Scroll Limit Picker Boundary & Validation Invariant
* **3-Hour Maximum Boundary**: Custom scroll limit is strictly capped at 3 hours (180 minutes). The hours picker restricts items to `0..3`. When 3 hours is selected, minutes are constrained to 0.
* **Informative Validation Feedback**: If duration exceeds the configured maximum, the confirm button is disabled and displays `'Cannot exceed ${_formatPreview(widget.maxMinutes)}'` rather than misleading min-limit labels.

---

## 18. Picture-in-Picture (PiP) Screen Time Tracking & Modal Navigation Insets

### 18.1 Kids Mode Picture-in-Picture (PiP) Continuous Screen Time Tracking
* **On-Screen PiP Window Detection**: When YouTube is minimized into Picture-in-Picture mode on the Home launcher or over another application, `DoomsAccessibilityService.kt` inspects the active `windows` collection using `flagRetrieveInteractiveWindows`.
* **Continuous Allowance Counting**: In Parents Mode (`prefs.isKidsModeEnabled == true`), YouTube playback in PiP mode contributes continuously to `prefs.shortsUsedSecondsToday` second-by-second via `onPeriodicTick()`.
* **Lockout Ejection & Dismissal**: As soon as `shortsUsedSecondsToday >= shortsLimitMinutes * 60` or when a 30-minute cooldown is active (`youtubeLockUntilTimestamp > now`):
  1. Background media and audio are immediately silenced with `destroyBackgroundMediaAndPlayer()`.
  2. The floating PiP window is dismissed using `dismissPictureInPictureIfPresent()`.
  3. `OverlayLockActivity.start(REASON_YOUTUBE_LOCKED)` is displayed in fullscreen.
* **Adult Focus Mode & Study Zone Immunity**: In Adult Mode and Library Study Zone, educational long-form videos playing in PiP remain 100% permitted (Invariant 2).

### 18.2 Modal Bottom Sheet Navigation Bar Clearance
* **Universal Bottom Sheet Insets**: All modal bottom sheets (`AccessibilityGuideDialog`, `_showGoalPickerSheet`, `KidsModePaywallDialog`, `AnnouncementModal`) must apply `MediaQuery.of(context).padding.bottom + 16` (or at least 32dp) to their bottom container padding.
* **Button Visibility**: Primary action buttons (`Continue to Accessibility Settings`, `Lock Focus & Start Studying`, and checkout CTAs) must float completely clear of the Android 3-button system navigation bar.

---

## 19. Slim Professional Rules UI & YouTube Lockout 5s Auto-Dismiss

### 19.1 Kids Mode YouTube Lock 5-Second Countdown Auto-Dismissal
* **Unified Auto-Dismiss Invariant**: When `REASON_YOUTUBE_LOCKED` triggers in `OverlayLockActivity.kt`, it must strictly invoke `startAutoDismissTimer(5)` rather than hanging on a static 30-minute countdown timer.
* **Auto-Home Execution**: The overlay smoothly counts down `5s -> 4s -> 3s -> 2s -> 1s -> 0s` and automatically redirects the child to the device Home Screen via `Intent.CATEGORY_HOME`.
* **Emergency PIN Access**: The Parent PIN toggle ("Unlock with Security PIN") remains visible. Tapping it freezes the countdown timer (`tvCountdown.text = "PAUSED"`), giving parents unlimited time to enter their 4-digit PIN to release the lockout.

### 19.2 Slim & Professional Short-Form Video Rules UI
* **Single-Row Horizontal Pill Carousel**: Presets for Unified Scroll Limit (`1m, 2m, 3m, 5m, 10m, 15m, 30m, 45m, 60m, + Custom`) and Lockout Cooldown (`15m, 30m, 1h, 2h, 4h, 8h, 12h, 24h, + Custom`) are rendered as sleek, single-row horizontally scrollable pill chips (`SingleChildScrollView(scrollDirection: Axis.horizontal)`). Bulky multi-line wrapped grids are strictly eliminated.
* **Header Live Value Pill**: Each card features a compact, tappable badge with an edit icon displaying the active setting, opening the custom duration picker directly.
* **Slim Fluid Slider**: Thinner modern slider track synced directly with selected presets.
* **Compact Card Padding**: Card padding is tightened to 14dp, reducing vertical page height by ~55% so the entire rules configuration fits comfortably on one screen.

---

## 20. Automatic Newly-Installed Game Detection & Kids/Study Mode Enforcement

### 20.1 Multi-Tier Zero-False-Positive Game Classification Hierarchy & Package Visibility
* **Package Visibility (`AndroidManifest.xml` `<queries>`)**: Declares `<intent>` queries for both `CATEGORY_LAUNCHER` and `CATEGORY_LEANBACK_LAUNCHER`, plus explicit `<package>` entries for `com.google.android.youtube`, `com.android.vending`, and `com.google.android.play.games`, guaranteeing `PackageManager` and `getInstallSourceInfo()` visibility without `QUERY_ALL_PACKAGES`.
* **Install Broadcast Listener & Delayed Hint Re-Checks**: `AppMonitorForegroundService` registers a dynamic `BroadcastReceiver` listening for `Intent.ACTION_PACKAGE_ADDED` and `Intent.ACTION_PACKAGE_REPLACED` (`dataScheme="package"`) via `ContextCompat.registerReceiver(..., ContextCompat.RECEIVER_EXPORTED)` for full Android 14–16 compatibility. On install/replace, it invalidates the `GameDetector` cache for the package, records `prefs.lastPlayStoreInstallTimestamp`, runs immediate classification, and schedules delayed re-checks (`+3s`, `+10s`, `+30s`) to catch asynchronous Play Store `PackageManager.setApplicationCategoryHint()` updates.
* **Tiered Classification Pipeline (`GameDetector`, cached per `(packageName, longVersionCode)`)**:
  * **Tier 0 (Hard Non-Game Safety Shield — Immediate `false` before heuristics)**:
    * Excludes self, `SYSTEM_BLACKLIST` (including Play Store `com.android.vending`, installers, settings, dialers, calculators, cameras), `isPaymentOrBankingApp()` (**Invariant 6**: Google Pay, PhonePe, Paytm, BHIM, banking/UPI/wallet/2FA authenticators), `isBrowserPackage()` (governed by Browser Parity Web Shield §16.2), explicit non-game OS categories (`CATEGORY_VIDEO`, `CATEGORY_AUDIO`, `CATEGORY_PRODUCTIVITY`, `CATEGORY_MAPS`, `CATEGORY_NEWS`, `CATEGORY_SOCIAL`, `CATEGORY_IMAGE`, `CATEGORY_ACCESSIBILITY` when `FLAG_IS_GAME == 0`), system apps (`FLAG_SYSTEM != 0` lacking `CATEGORY_GAME`/`FLAG_IS_GAME`), and known social/video/educational/OEM utility packages.
  * **Tier 1 (Official Android Metadata)**:
    * `ApplicationInfo.CATEGORY_GAME` (API 26+) or `ApplicationInfo.FLAG_IS_GAME`.
  * **Tier 2 (`PackageManager` Manifest & Component Signatures via `GET_META_DATA | GET_ACTIVITIES | GET_CONFIGURATIONS`)**:
    * Google Play Games metadata (`com.google.android.gms.games.APP_ID`, `com.google.android.gms.games.unityVersion`), Unreal metadata (`com.epicgames.ue4.*` / `com.epicgames.unreal.*`), or `<uses-feature android:name="android.hardware.gamepad" />`.
    * Game-engine entry-point activities: Unity launcher activities (`UnityPlayerActivity`, `UnityPlayerGameActivity`, `UnityPlayerProxyActivity`, or `unityplayer.UnityActivity` on the `MAIN`/`LAUNCHER` activity—specifically excluding Unity-as-a-Library non-game host apps), Unreal (`GameActivity`/`SplashActivity`), Godot (`Godot`/`GodotApp`/`GodotActivity`), Defold (`DefoldActivity`), Solar2D (`CoronaActivity`), GameMaker (`RunnerActivity`), Jetpack Game SDK (`com.google.androidgamesdk.GameActivity`), and Cocos2d-x (`AppActivity`/`Cocos2dxActivity`).
  * **Tier 3 (APK ZIP Central Directory Native `.so` Engine Fingerprinting)**:
    * Inspects entry names across `publicSourceDir` and `splitSourceDirs` using `ZipFile` (with `nativeLibraryDir` fallback), handling modern `extractNativeLibs="false"` Play App Bundles where `nativeLibraryDir` is empty.
    * Unambiguous game-engine `.so` matches (`libUE4.so`, `libUnreal.so`, `libgodot*`, `libcocos2d*`, `libcocos.so`, `libyoyo.so`, `libcorona.so`, `libdefold.so`, `libdmengine.so`, `libgdx*`, `libgameactivity.so`, `liblove.so`, `libgideros.so`, `libroblox.so`, `libminecraftpe.so`, `libAkSoundEngine.so`), plus contextual `libunity.so`/`libil2cpp.so` guarded against non-game host frameworks (`libflutter.so`, `libreactnativejni.so`, `libhermes.so`).
  * **Tier 4 (Fused Installer-Time & Live Accessibility Canvas Corroboration, `score >= 2`)**:
    * Requires at least two independent corroborating signals (never blocking calculators, browsers, cameras, video players, or study apps on Play Store install alone):
      * **Signal A (+1)**: Play Store install source (`com.android.vending` via `getInstallSourceInfo`) installed within 15 minutes or matching `prefs.lastPlayStoreInstallTimestamp`.
      * **Signal B (+1)**: Manifest declares `android.app.NativeActivity` or landscape-locked launcher orientation without `android.permission.CAMERA`.
      * **Signal C (+1)**: Live `DoomsAccessibilityService` tree check (`isLiveGameAccessibilityTree`) detecting a dominant `SurfaceView` or `GLSurfaceView` ($\ge 75\%$ screen area) with a flat game UI ($\le 2$ non-empty text/button controls and zero `EditText` or `SeekBar`).
      * **Signal D (+1)**: Game-domain manifest/middleware signals (`libfmod*`, `libbox2d.so`, `android.app.lib_name`, `com.unity3d.services.ads`/`com.unity3d.ads`, or contextual `libunity.so` without non-game host frameworks).
  * **Transient Fresh-Install Re-Evaluation**: Packages installed $< 90\text{s}$ ago returning `false` without a live `rootNode` are not permanently negative-cached, enabling seamless detection when delayed Play Store hints arrive or the game renders its canvas on immediate launch.
* **Live Runtime Verification & Device Sync**: During service startup, `GameLimitsScreen` load, accessibility events, and foreground ticks, any launchable or active app classified as a Game by `GameDetector` that is not manually exempted (`!prefs.exemptedGames.contains(pkg)`) is automatically added to `prefs.restrictedApps` whenever `prefs.isAutoRestrictGamesEnabled == true`.
* **Play Store Exemption Preserved**: Google Play Store (`com.android.vending`) remains accessible in Kids Mode; newly downloaded games are captured automatically without blocking store access.

### 20.2 Mode-Scoped Game Pool Enforcement, Single-Rate Tracking & Scoped PIN Reset
* **Strict Kids Mode & Study Zone Scoping**: Daily game time limits (`prefs.gameLimitMinutes * 60` seconds) and immediate Study Zone blocks against `prefs.restrictedApps` are enforced **strictly when `prefs.isKidsModeEnabled == true || prefs.isStudyZoneActive == true`**.
* **Adult Focus Immunity**: When both Kids Mode and Library Study Zone are OFF, adults may play games freely with zero background usage accumulation or Kids Mode lockouts.
* **Shared Pool Lockout & Foreground Continuity**: Any newly installed game inherits the shared `totalUsed` daily game counter; if the daily quota is already exhausted, launching the newly installed game triggers `ejectToHome()` + `REASON_GAME_LIMIT` with 5-second countdown auto-dismiss immediately. `AppMonitorForegroundService` maintains `lastKnownForegroundPkg` across ticks (avoiding short `UsageEvents` window expiry), while `DoomsAccessibilityService` ignores transient overlays and refreshes `activePackage` from `rootInActiveWindow` on every tick branch.
* **Single-Rate Synchronized Usage Tracking**: `AppPreferences.addAppUsageSeconds()` is `@Synchronized` with an atomic timestamp deduplication guard (`< 850ms`) so `AppMonitorForegroundService` and `DoomsAccessibilityService` together count at most 1 second per real elapsed second (eliminating 2x quota burn).
* **Scoped PIN Emergency Reset**: Entering the valid 4-digit Parent PIN resets daily game usage (`resetGamesUsageEmergency()`) **only** when the lock reason is `OverlayLockActivity.REASON_GAME_LIMIT`, preventing Shorts or YouTube PIN overrides from inadvertently resetting Kids Mode daily game quotas.

### 20.3 Parent Exemption List & Silent Background Control
* **Pre-Existing & Newly Installed Games**: When `isAutoRestrictGamesEnabled == true`, both newly installed games and any pre-existing unexempted games already on the device (including those detected via Tiers 2–4) are automatically included in `restrictedApps` and surfaced in `GameLimitsScreen` under `"Games Only"`.
* **Manual Exemption Persistence**: Toggling any game OFF in `GameLimitsScreen` removes its package from `restrictedApps` and records it in `prefs.exemptedGames`, ensuring it stays unlocked permanently until manually re-enabled.
* **Zero Notification Spam & UI Control**: Auto-restriction runs silently in the background with no push alerts, governed by a visible `"Auto-Restrict New & Installed Games"` switch inside `GameLimitsScreen`.

---

## 21. Settings & Trust Hub, Privacy Corner & Legal Suite

### 21.1 Settings & Trust Hub (`SettingsTrustScreen`)
* **Dashboard Entry Point**: Accessible from the top-right Settings icon in `DashboardScreen`'s glass app bar without requiring Parent PIN entry (read-only trust and support pages).
* **Silver-White Visual Consistency**: Uses DoomsBlocker's `#F8FAFC` Silver-White surface, rounded `#FFFFFF` cards with subtle `#E2E8F0` borders, and bottom safe-area navigation padding.
* **Core Menu Sections**:
  1. **Trust & Safety**:
     * **Privacy Corner (`PrivacyCornerScreen`)**: Plain-language breakdown of 100% on-device storage (zero cloud tracking/analytics), Banking & UPI Immunity (Invariant 6: strict zero-touch exclusion of GPay, BHIM, PhonePe, Paytm, and PINs), and exact Accessibility / Usage Access scope.
  2. **Support & Growth**:
     * **Contact Us / Send Feedback**: Launches pre-filled `mailto:nkbhagatkar@gmail.com` intent with dynamic app version and Android device metadata.
     * **Share DoomsBlocker**: Invokes native `share_plus` sheet with Play Store link (`https://play.google.com/store/apps/details?id=com.doomsblocker.app`).
     * **Rate us on Play Store**: Opens the Play Store listing (`https://play.google.com/store/apps/details?id=com.doomsblocker.app`).
  3. **Legal (`LegalHubScreen`)**:
     * **Terms of Use**: Native offline-readable usage terms.
     * **Privacy Policy**: Native offline-readable policy detailing local-only data handling and privacy contact (`nkbhagatkar@gmail.com`).
     * **Payment Policy**: Native offline-readable billing terms aligned with **Invariant 7** (Adult Focus Mode & Library Study Zone 100% free; Kids Mode 9-day free trial + ₹9.00/year prepaid pass `doomsblocker_kids_annual_9inr` with zero auto-debit mandate via Google Play Billing).
  4. **Dynamic Version Footer**: Displays the live app `versionName` and `versionCode` retrieved dynamically from `PackageManager`.
* **Deferred Scope**: `Our Mission` (founder photo & goal card) is deferred until founder media assets and copy are provided.

---

## 22. Upfront Google Account Gate & Cloud Trial Ledger (Firebase Free Spark Tier)

### 22.1 Upfront Google Account Gate
* **First-Launch Entry**: On fresh install (when `!AuthService.isSignedIn`), the app presents the **Google Account Gate** (`WelcomeSignInScreen`) as the very first screen before `OnboardingSetupScreen` (permissions & Parent PIN) and `DashboardScreen`.
* **Google-Only Provider**: Supports **Google Sign-In** only (no Instagram login; Meta deprecated consumer Basic Display login).
* **Zero Test Bypass in Release**: `AuthService.signInWithGoogle()` must **never** fall back to `simulateTestUserLogin()` in release builds (`kReleaseMode`); real Google authentication is required.
* **Sign Out & Account Switching**: `SettingsTrustScreen` displays the signed-in Google email and provides a **Sign Out** action that signs out of Google/Firebase and returns to `WelcomeSignInScreen`.
* **In-App Account & Data Deletion**: `SettingsTrustScreen` provides **Delete Account & Cloud Data** (`AuthService.deleteAccountAndData()`), permanently deleting the user's `users/{uid}` Firestore document and Firebase Auth account in compliance with Google Play's App Account Deletion policy.

### 22.2 Cloud Trial Ledger (9-Day Trial + Prepaid ₹9/Year Pass)
* **Free Spark Tier Architecture**: Uses Firebase Auth + Cloud Firestore (`users/{uid}`) on the ₹0/month Spark Plan (no credit card required).
* **Cross-Uninstall Trial Persistence**:
  * On first Google Sign-In for a given account, Firestore records `trialStartedAt = FieldValue.serverTimestamp()` (only if the document does not already exist).
  * On subsequent logins (including after app uninstall & reinstall), `SubscriptionService` reads `trialStartedAt` from Firestore and computes `trialDaysRemaining` against current time, preventing uninstall-reinstall trial resets.
* **Prepaid Pass Preserved (Invariant 7)**: Kids Mode continues to use the **₹9.00/year Prepaid Pass** (`doomsblocker_kids_annual_9inr`, zero auto-debit mandate) via Google Play Billing once the 9-day trial expires.

---

## 23. Priority-Gated Force Update & Staged Rollout Invariant
* **Priority-Gated Immediate Update**: `InAppUpdateService.checkForImmediateUpdate()` enforces a non-dismissible blocking update **only** when Google Play `updatePriority >= 4` and `isImmediateAllowed == true`. Normal releases (`priority < 4`) present a dismissible soft update dialog (`Later` / `Update Now`) so users are never stranded if a rollout is halted.
* **Two-Stage Release Gate**: Every new release is verified on **Internal Testing** first before promoting to staged percentage rollouts (`10% -> 50% -> 100%`) in Closed Testing / Production.

---

## 24. Google Pay-Safe Onboarding (Optional Accessibility Invariant)
* **GPay-Safe Core Gate**: `AppGatewayScreen`, `OnboardingSetupScreen`, and `DashboardScreen` require only `overlay` and `usageStats` permissions (plus Parent PIN) to enter and operate the Dashboard.
* **Optional Accessibility**: `Accessibility Service` is presented as **Optional** during setup so Google Pay users (and Closed Testing testers) can keep Accessibility OFF without GPay payment blocks, while `AppMonitorForegroundService` (`UsageStats`) enforces game limits, newly installed Play Store games, Kids Mode social media blocks, Study Zone, and daily YouTube app limits.
* **Zero Accessibility Prompts in Closed Testing**: `OnboardingSetupScreen` and `PermissionsGuideScreen` hide Accessibility prompts during Closed Testing so no tester can accidentally trigger Google Pay blocks.

---

## 25. Kids Mode Uninstall Protection & 2-Tier Forgot-PIN Recovery
* **Device Admin Uninstall Protection**: `DoomsDeviceAdminReceiver` (`BIND_DEVICE_ADMIN`) prevents children from uninstalling DoomsBlocker while enabled in `KidsModeScreen`. Deactivating Uninstall Protection inside `KidsModeScreen` strictly requires Parent PIN verification (`PinDialog.show`).
* **2-Tier Forgot-PIN Recovery (`PinDialog` + `MainActivity`)**:
  1. **Device Lock Present (`KeyguardManager.isDeviceSecure == true`)**: Verifies Parent identity via phone screen lock / biometrics (`authenticateDeviceOwner()`).
  2. **No Screen Lock (`isDeviceSecure == false`)**: Never auto-grants PIN reset; requires re-authenticating with the **registered Google account** (`AuthService.verifyRegisteredGoogleAccount()`) matching `currentUserEmail`.
