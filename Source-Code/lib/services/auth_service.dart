import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firebase_bootstrap.dart';

/// Firebase Authentication wrapper for CalmCampus.
/// Safe to instantiate before Firebase config is added.
class AuthService {
  AuthService({FirebaseAuth? auth}) {
    _auth = auth;
  }

  FirebaseAuth? _auth;

  FirebaseAuth? get _instance {
    if (!FirebaseBootstrap.initialized) return null;
    return _auth ??= FirebaseAuth.instance;
  }

  bool get isAvailable => _instance != null;

  Stream<User?> authStateChanges() {
    final auth = _instance;
    if (auth == null) return const Stream<User?>.empty();
    return auth.authStateChanges();
  }

  User? get currentUser => _instance?.currentUser;

  Future<UserCredential?> signInAnonymously() async {
    final auth = _instance;
    if (auth == null) return null;
    return auth.signInAnonymously();
  }

  Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _instance;
    if (auth == null) return null;
    return auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<UserCredential?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final auth = _instance;
    if (auth == null) return null;
    final cred = await auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user?.updateDisplayName(name.trim());
    await cred.user?.reload();
    return cred;
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    final auth = _instance;
    if (auth == null) return;
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    final auth = _instance;
    if (auth == null) return;
    await auth.signOut();
  }

  void debugLogStatus() {
    if (!kDebugMode) return;
    debugPrint('Auth ready: ${_instance != null}, user: ${currentUser?.uid ?? 'none'}');
  }
}
