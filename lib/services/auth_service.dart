import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages Google Sign-In + Firebase Auth for Parent Identity & Cloud Trial Ledger.
class AuthService {
  static const String _keyParentEmail = 'auth_parent_email';
  static const String _keyParentUid = 'auth_parent_uid';
  static const String _keyIsSignedIn = 'auth_is_signed_in';

  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _webClientId =
      '371931303362-1f7s3cbd6hh3dgfta8r4sfhs1quco46p.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email'],
    serverClientId: _webClientId,
  );

  String? _currentUserEmail;
  String? _currentUserUid;
  String? _lastError;
  bool _isSignedIn = false;

  String? get currentUserEmail => _currentUserEmail;
  String? get currentUserUid => _currentUserUid;
  String? get lastError => _lastError;
  bool get isSignedIn => _isSignedIn;

  final StreamController<bool> _authStateController = StreamController<bool>.broadcast();
  Stream<bool> get authStateChanges => _authStateController.stream;

  /// Initializes cached authentication state and syncs with FirebaseAuth if available
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null && fbUser.email != null) {
        _currentUserUid = fbUser.uid;
        _currentUserEmail = fbUser.email;
        _isSignedIn = true;
        await prefs.setString(_keyParentEmail, fbUser.email!);
        await prefs.setString(_keyParentUid, fbUser.uid);
        await prefs.setBool(_keyIsSignedIn, true);
        _authStateController.add(true);
        return;
      }
    } catch (_) {}

    _currentUserEmail = prefs.getString(_keyParentEmail);
    _currentUserUid = prefs.getString(_keyParentUid);
    _isSignedIn = (prefs.getBool(_keyIsSignedIn) ?? false) && _currentUserEmail != null;
    _authStateController.add(_isSignedIn);
  }

  /// Initiates real Google Sign-In + Firebase credential exchange.
  /// Never falls back to simulated login in release builds.
  Future<String?> signInWithGoogle() async {
    _lastError = null;
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        _lastError = 'Sign-in cancelled by user.';
        return null;
      }

      String uid = account.id;
      try {
        final GoogleSignInAuthentication googleAuth = await account.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final UserCredential userCred =
            await FirebaseAuth.instance.signInWithCredential(credential);
        if (userCred.user != null) {
          uid = userCred.user!.uid;
        }
      } catch (fbErr) {
        _lastError = 'Firebase auth failed: $fbErr';
        debugPrint('[AuthService] Firebase credential exchange error: $fbErr');
        if (kReleaseMode) {
          await _googleSignIn.signOut();
          return null;
        }
      }

      _currentUserEmail = account.email;
      _currentUserUid = uid;
      _isSignedIn = true;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyParentEmail, account.email);
      await prefs.setString(_keyParentUid, uid);
      await prefs.setBool(_keyIsSignedIn, true);

      _authStateController.add(true);
      debugPrint('[AuthService] Signed in as ${account.email} (uid=$uid)');
      return account.email;
    } catch (e) {
      _lastError = 'Google Sign-In error: $e';
      debugPrint('[AuthService] Google Sign-In error: $e');
      return null;
    }
  }

  /// Verifies the currently registered Google account for Forgot-PIN recovery
  /// on devices that have no screen lock.
  Future<bool> verifyRegisteredGoogleAccount() async {
    final expectedEmail = _currentUserEmail;
    if (expectedEmail == null || expectedEmail.isEmpty) {
      return false;
    }
    try {
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) return false;
      return account.email.toLowerCase() == expectedEmail.toLowerCase();
    } catch (e) {
      _lastError = 'Google verification error: $e';
      return false;
    }
  }

  /// Signs out of Google and Firebase and clears cached session state
  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await _googleSignIn.signOut();
    } catch (_) {}

    _currentUserEmail = null;
    _currentUserUid = null;
    _isSignedIn = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyParentEmail);
    await prefs.remove(_keyParentUid);
    await prefs.setBool(_keyIsSignedIn, false);

    _authStateController.add(false);
  }

  /// Deletes the user's Cloud Firestore trial record and Firebase Auth account
  /// to comply with Google Play's App Account Deletion policy.
  Future<bool> deleteAccountAndData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final uid = user?.uid ?? _currentUserUid;
      if (uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).delete();
        } catch (e) {
          debugPrint('[AuthService] Firestore delete note: $e');
        }
      }
      if (user != null) {
        await user.delete();
      }
      await signOut();
      return true;
    } catch (e) {
      _lastError = 'Account deletion requires recent sign-in: $e';
      debugPrint('[AuthService] deleteAccountAndData error: $e');
      return false;
    }
  }
}
