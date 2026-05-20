import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _avatarBase64 = '';
  String get avatarBase64 => _avatarBase64;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  AuthService() {
    // Automatically load/clear avatar whenever auth state changes
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _loadAvatar();
      } else {
        _avatarBase64 = '';
        notifyListeners();
      }
    });
  }

  Future<void> _loadAvatar() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      _avatarBase64 = (doc.data()?['avatar'] as String?) ?? '';
      notifyListeners();
    } catch (_) {}
  }

  // Register
  Future<String?> register({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      await credential.user?.updateDisplayName(name.trim());

      _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'uid': credential.user!.uid,
        'name': name.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'avatar': '',
      }).catchError((e) {
        // ignore: avoid_print
        print('Firestore profile write failed: $e');
      });

      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('Register FirebaseAuthException code: ${e.code} | message: ${e.message}');
      return _parseAuthError(e.code);
    } catch (e) {
      // ignore: avoid_print
      print('Register error: $e');
      return 'Something went wrong. Please try again.';
    }
  }

  // Login
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      // ignore: avoid_print
      print('FirebaseAuthException code: ${e.code} | message: ${e.message}');
      return _parseAuthError(e.code);
    } catch (e) {
      // ignore: avoid_print
      print('Login error: $e');
      return 'Something went wrong. Please try again.';
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Upload profile photo — compressed base64 stored in Firestore (no Storage needed)
  Future<String?> uploadAvatar(Uint8List bytes) async {
    try {
      final base64Str = base64Encode(bytes);
      final uid = currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(uid)
          .set({'avatar': base64Str}, SetOptions(merge: true));
      _avatarBase64 = base64Str;
      notifyListeners();
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('uploadAvatar error: $e');
      return 'Failed to upload photo. Please try again.';
    }
  }

  // Update display name
  Future<String?> updateDisplayName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name);
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({'name': name});
      notifyListeners();
      return null;
    } catch (e) {
      return 'Failed to update profile.';
    }
  }

  // Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData() async {
    if (currentUser == null) return null;
    final doc = await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .get();
    return doc.data();
  }

  String _parseAuthError(String code) {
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
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
