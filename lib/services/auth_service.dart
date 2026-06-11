import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;
  final UserModel? user;

  const AuthResult._({required this.success, this.errorMessage, this.user});

  factory AuthResult.ok(UserModel user) =>
      AuthResult._(success: true, user: user);

  factory AuthResult.err(String message) =>
      AuthResult._(success: false, errorMessage: message);
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Explicitly using the Web Client ID from your google-services.json
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '802873634623-4vgn42svtki4e9ve9f24mufvehh8fabl.apps.googleusercontent.com',
  );

  static const String _bakerPin = '2580';

  bool loginWithBakerPin(String pin) => pin == _bakerPin;

  User? get currentFirebaseUser => _auth.currentUser;
  Stream<User?> get authStateStream => _auth.authStateChanges();

  // ── Register with email ───────────────────────────────────────────────────
  Future<AuthResult> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);

      final now = DateTime.now();
      final user = UserModel(
        uid: credential.user!.uid,
        name: name,
        email: email,
        phone: phone,
        role: UserRole.customer,
        status: UserStatus.active,
        createdAt: now,
        updatedAt: now,
      );

      await _db.collection('users').doc(credential.user!.uid).set(user.toFirestore());
      return AuthResult.ok(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return AuthResult.err('Registration failed. Please try again.');
    }
  }

  // ── Login with email ──────────────────────────────────────────────────────
  Future<AuthResult> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();

      if (!doc.exists) {
        await _auth.signOut();
        return AuthResult.err('Account not found. Please register first.');
      }

      final user = UserModel.fromFirestore(doc);

      if (user.status == UserStatus.suspended) {
        await _auth.signOut();
        return AuthResult.err('Your account has been suspended.');
      }

      if (user.status == UserStatus.deleted) {
        await _auth.signOut();
        return AuthResult.err('Account no longer exists.');
      }

      await _db.collection('users').doc(uid).update({
        'lastActiveAt': FieldValue.serverTimestamp(),
      });

      return AuthResult.ok(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return AuthResult.err('Login failed. Please try again.');
    }
  }

  // ── Google Sign-In ────────────────────────────────────────────────────────
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Sign out first to force account picker
      await _googleSignIn.signOut();
      
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return AuthResult.err('Google sign-in was cancelled.');
      }

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user!;
      final uid = firebaseUser.uid;

      final doc = await _db.collection('users').doc(uid).get();

      if (doc.exists) {
        await _db.collection('users').doc(uid).update({
          'lastActiveAt': FieldValue.serverTimestamp(),
        });
        return AuthResult.ok(UserModel.fromFirestore(doc));
      } else {
        final now = DateTime.now();
        final user = UserModel(
          uid: uid,
          name: firebaseUser.displayName ?? 'User',
          email: firebaseUser.email ?? '',
          phone: firebaseUser.phoneNumber ?? '',
          role: UserRole.customer,
          status: UserStatus.active,
          profileImageUrl: firebaseUser.photoURL,
          createdAt: now,
          updatedAt: now,
        );

        await _db.collection('users').doc(uid).set(user.toFirestore());
        return AuthResult.ok(user);
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      print('DEBUG: Google Sign-In Error: $e');
      return AuthResult.err('Google sign-in failed. Please ensure your device has internet and try again.');
    }
  }

  // ── Forgot Password ───────────────────────────────────────────────────────
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return const AuthResult._(success: true);
    } on FirebaseAuthException catch (e) {
      return AuthResult.err(_authErrorMessage(e.code));
    } catch (e) {
      return AuthResult.err('Failed to send reset email.');
    }
  }

  // ── Sign out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  // ── Fetch profile ─────────────────────────────────────────────────────────
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } catch (_) {
      return null;
    }
  }

  Stream<UserModel?> getUserProfileStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  // ── Update profile ────────────────────────────────────────────────────────
  Future<bool> updateProfile({
    required String uid,
    String? name,
    String? phone,
    String? profileImageUrl,
  }) async {
    try {
      final updates = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
      await _db.collection('users').doc(uid).update(updates);
      if (name != null) await _auth.currentUser?.updateDisplayName(name);
      return true;
    } catch (_) {
      return false;
    }
  }

  String _authErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
