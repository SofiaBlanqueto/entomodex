import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Inicio de sesión con Google mediante Firebase Auth.
/// En web usa una ventana emergente; en móvil, el flujo del proveedor.
class AuthService {
  AuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Códigos que significan "el usuario cerró o canceló", no un error real.
  static const _cancelCodes = {
    'popup-closed-by-user',
    'cancelled-popup-request',
    'web-context-canceled',
    'web-context-cancelled',
    'canceled',
    'user-cancelled',
  };

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<User?> signInWithGoogle() {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    return _signIn(provider);
  }

  /// Devuelve null si el usuario cancela; lanza FirebaseAuthException en
  /// cualquier otro error.
  Future<User?> _signIn(AuthProvider provider) async {
    try {
      final credential = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      return credential.user;
    } on FirebaseAuthException catch (e) {
      if (_cancelCodes.contains(e.code)) return null;
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();
}
