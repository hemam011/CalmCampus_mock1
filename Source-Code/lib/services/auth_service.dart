import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firebase_bootstrap.dart';

/// Lightweight auth wrapper. Works only when Firebase is configured/initialized.
class AuthService {
  AuthService({FirebaseAuth? auth}) {
    _auth = auth;
  }

  FirebaseAuth? _auth;

  FirebaseAuth? get _instance {
    if (!FirebaseBootstrap.initialized) return null;
    return _auth ??= FirebaseAuth.instance;
  }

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
