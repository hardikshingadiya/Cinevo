import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  static const Duration _authTimeout = Duration(seconds: 15);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Signs in an existing user with email and password.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();

    try {
      final credential = await _auth
          .signInWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          )
          .timeout(_authTimeout);
      await syncUsernameFromFirestore();
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthErrorCode(e.code));
    } on TimeoutException {
      throw const AuthFailure(
        'Request timed out. Please check your connection and try again.',
      );
    } catch (_) {
      throw const AuthFailure(
        'Unable to sign in right now. Please try again.',
      );
    }
  }

  /// Registers a new user with email, password, and permanent username.
  Future<UserCredential> registerWithEmail({
    required String username,
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedUsername = username.trim();

    try {
      final credential = await _auth
          .createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          )
          .timeout(_authTimeout);
      if (trimmedUsername.isNotEmpty) {
        await updateUsername(trimmedUsername);
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthErrorCode(e.code));
    } on TimeoutException {
      throw const AuthFailure(
        'Request timed out. Please check your connection and try again.',
      );
    } catch (_) {
      throw const AuthFailure(
        'Unable to create account right now. Please try again.',
      );
    }
  }

  /// Signs in with Google using Firebase federated provider auth.
  /// Returns null if the user dismissed the sign-in flow.
  Future<UserCredential?> signInWithGoogle() async {
    final googleProvider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});

    try {
      if (kIsWeb) {
        return await _auth
            .signInWithPopup(googleProvider)
            .timeout(const Duration(seconds: 30));
      }
      return await _auth
          .signInWithProvider(googleProvider)
          .timeout(const Duration(seconds: 30));
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'user-cancelled') {
        return null;
      }
      throw AuthFailure(_mapAuthErrorCode(e.code));
    } on TimeoutException {
      throw const AuthFailure(
        'Google sign-in timed out. Please try again.',
      );
    } catch (_) {
      throw const AuthFailure(
        'Google sign-in failed. Please try again.',
      );
    }
  }

  Future<void> updateUsername(String username) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final trimmed = username.trim();
    if (trimmed.isEmpty) return;

    try {
      await user.updateDisplayName(trimmed);
      await user.reload();
    } catch (_) {
      // Offline or transient auth update error; still attempt Firestore save if online.
    }

    try {
      await _firestore.collection('users').doc(user.uid).set(
        {
          'username': trimmed,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      // Offline: will sync when online.
    }
  }

  /// Hydrates FirebaseAuth displayName from users/{uid} if missing on a new device.
  Future<void> syncUsernameFromFirestore() async {
    final user = _auth.currentUser;
    if (user == null) return;
    if ((user.displayName ?? '').trim().isNotEmpty) return;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final remoteName = (doc.data()?['username'] as String?)?.trim();
      if (remoteName != null && remoteName.isNotEmpty) {
        await user.updateDisplayName(remoteName);
        await user.reload();
      }
    } catch (_) {
      // Ignore offline errors.
    }
  }

  Future<void> signOut() => _auth.signOut();

  String _mapAuthErrorCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      case 'popup-blocked':
        return 'Sign-in popup was blocked by the browser. Allow popups and try again.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
