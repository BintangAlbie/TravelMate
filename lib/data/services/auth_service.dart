import 'package:firebase_auth/firebase_auth.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/errors/app_exception.dart';

class AuthService {
  FirebaseAuth get _auth {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException(
        'Firebase belum terhubung. Jalankan `flutterfire configure` terlebih dahulu.',
      );
    }
    return FirebaseAuth.instance;
  }

  Stream<User?> authStateChanges() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<User?>.value(null);
    }
    return FirebaseAuth.instance.authStateChanges();
  }

  User? get currentUser =>
      FirebaseBootstrap.isInitialized ? FirebaseAuth.instance.currentUser : null;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    }
  }

  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    }
  }

  Future<void> signOut() async {
    if (!FirebaseBootstrap.isInitialized) return;
    await FirebaseAuth.instance.signOut();
  }
}
