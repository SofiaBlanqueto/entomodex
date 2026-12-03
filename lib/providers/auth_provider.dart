import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// Emite el usuario actual cada vez que inicia o cierra sesión.
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges,
);

/// Atajo: el usuario actual o null.
final currentUserProvider = Provider<User?>(
  (ref) => ref.watch(authStateProvider).value,
);
