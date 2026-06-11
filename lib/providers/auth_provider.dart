// ─────────────────────────────────────────────────────────────────────────────
// Auth Provider
// Bridges AuthService ↔ UI. Holds current user state, login/register actions.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isCustomer => _user?.role == UserRole.customer;
  bool get isBaker => _user?.role == UserRole.baker;

  AuthProvider() {
    _init();
  }

  // ── Listen to Firebase auth state changes ──────────────────────────────────
  void _init() {
    FirebaseAuth.instance.authStateChanges().listen((firebaseUser) async {
      if (firebaseUser == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        notifyListeners();
      } else {
        await _loadUserProfile(firebaseUser.uid);
      }
    });
  }

  Future<void> _loadUserProfile(String uid) async {
    final profile = await _authService.getUserProfile(uid);
    if (profile != null) {
      _user = profile;
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
      _user = null;
    }
    notifyListeners();
  }

  // ── Register ───────────────────────────────────────────────────────────────
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.registerWithEmail(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );

    _setLoading(false);

    if (result.success) {
      return true;
    } else {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }
  }

  // ── Login with email/password ──────────────────────────────────────────────
  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.loginWithEmail(
      email: email,
      password: password,
    );

    _setLoading(false);

    if (result.success) {
      _user = result.user;
      return true;
    } else {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }
  }

  // ── Google Sign-In ────────────────────────────────────────────────────────
  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _clearError();

    final result = await _authService.signInWithGoogle();
    
    _setLoading(false);

    if (result.success) {
      _user = result.user;
      return true;
    } else {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }
  }

  // ── Baker PIN login ────────────────────────────────────────────────────────
  Future<bool> loginWithBakerPin(String pin) async {
    _setLoading(true);
    _clearError();
    final isCorrect = _authService.loginWithBakerPin(pin);
    _setLoading(false);
    if (isCorrect && _user != null) {
      // Force role to baker so isBaker returns true
      _user = _user!.copyWith(role: UserRole.baker);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } else {
      _errorMessage = 'Invalid Baker PIN';
      notifyListeners();
      return false;
    }
  }

  // ── Forgot password ────────────────────────────────────────────────────────
  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.sendPasswordResetEmail(email);

    _setLoading(false);

    if (!result.success) {
      _errorMessage = result.errorMessage;
      notifyListeners();
    }

    return result.success;
  }

  // ── Update profile ─────────────────────────────────────────────────────────
  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? profileImageUrl,
  }) async {
    if (_user == null) return false;
    _setLoading(true);
    _clearError();

    final success = await _authService.updateProfile(
      uid: _user!.uid,
      name: name,
      phone: phone,
      profileImageUrl: profileImageUrl,
    );

    if (success) {
      await _loadUserProfile(_user!.uid);
    } else {
      _errorMessage = 'Failed to update profile';
    }

    _setLoading(false);
    return success;
  }

  // ── Sign out ───────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Refresh user profile from Firestore ───────────────────────────────────
  Future<void> refreshUser() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;
    await _loadUserProfile(firebaseUser.uid);
  }

  // ── Listen to user profile stream (real-time) ─────────────────────────────
  void listenToUserProfile(String uid) {
    _authService.getUserProfileStream(uid).listen((updatedUser) {
      if (updatedUser != null) {
        _user = updatedUser;
        notifyListeners();
      }
    });
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
