import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/user_service.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticatedUser,
  authenticatedMitraPending,
  authenticatedMitra,
  authenticatedAdmin,
}

/// Mengelola sesi Firebase Authentication & verifikasi 3 role (user, mitra, admin) dari Firestore.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    UserService? userService,
  })  : _authService = authService ?? AuthService(),
        _userService = userService ?? UserService() {
    _subscribeAuthChanges();
  }

  final AuthService _authService;
  final UserService _userService;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserModel?>? _profileSub;
  AuthStatus _status = AuthStatus.initializing;
  UserModel? _currentUser;
  bool _isBusy = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  bool get isAdmin => _status == AuthStatus.authenticatedAdmin;
  bool get isMitra =>
      _status == AuthStatus.authenticatedMitra ||
      _status == AuthStatus.authenticatedMitraPending;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticatedUser ||
      _status == AuthStatus.authenticatedMitraPending ||
      _status == AuthStatus.authenticatedMitra ||
      _status == AuthStatus.authenticatedAdmin;

  AuthStatus _statusForProfile(UserModel profile) {
    if (profile.isAdmin) return AuthStatus.authenticatedAdmin;
    if (profile.isMitra) {
      return profile.isApprovedMitra
          ? AuthStatus.authenticatedMitra
          : AuthStatus.authenticatedMitraPending;
    }
    return AuthStatus.authenticatedUser;
  }

  void _subscribeAuthChanges() {
    _authSub = _authService.authStateChanges().listen(
      (firebaseUser) async {
        if (firebaseUser == null) {
          _profileSub?.cancel();
          _profileSub = null;
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
          notifyListeners();
          return;
        }
        await _resolveUserRole(firebaseUser.uid);
      },
      onError: (_) {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      },
    );
  }

  Future<void> _resolveUserRole(String uid) async {
    try {
      final profile = await _userService.getUserByUid(uid);
      if (profile == null || !profile.hasValidRole) {
        await _authService.signOut();
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        _errorMessage =
            'Profil akun tidak valid. Silakan hubungi tim dukungan.';
        notifyListeners();
        return;
      }

      _currentUser = profile;
      _errorMessage = null;
      _status = _statusForProfile(profile);
      _watchProfileLive(uid);
      notifyListeners();
    } on AppException catch (e) {
      await _authService.signOut();
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      await _authService.signOut();
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Gagal memverifikasi profil pengguna. Silakan coba lagi.';
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final cred = await _authService.signIn(email: email, password: password);
      final uid = cred.user?.uid;
      if (uid == null) {
        throw const AppException('Akun tidak ditemukan.');
      }
      await _resolveUserRole(uid);
      return isAuthenticated;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal masuk ke akun. Coba lagi.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  /// Registrasi publik: `user` (Wisatawan) atau `mitra` (Pengelola Destinasi + wajib bukti foto).
  /// Role `admin` tidak pernah diizinkan dari form registrasi.
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    bool registerAsMitra = false,
    String? mitraBusinessName,
    Uint8List? mitraProofBytes,
  }) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      if (registerAsMitra &&
          (mitraProofBytes == null || mitraProofBytes.isEmpty)) {
        throw const AppException(
          'Foto bukti kepemilikan / foto lokasi real tempat wisata wajib diunggah.',
        );
      }

      final cred = await _authService.register(
        email: email,
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid == null) {
        throw const AppException('Gagal membuat akun pengguna.');
      }

      final profile = await _userService.createUserProfile(
        uid: uid,
        name: name,
        email: email,
        phone: phone,
        registerAsMitra: registerAsMitra,
        mitraBusinessName: mitraBusinessName,
        mitraProofBytes: mitraProofBytes,
      );
      _currentUser = profile;
      _status = _statusForProfile(profile);
      _watchProfileLive(uid);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Registrasi gagal. Periksa koneksi dan coba lagi.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> resubmitMitraProof({
    required String businessName,
    required Uint8List proofBytes,
  }) async {
    final user = _currentUser;
    if (user == null) return false;
    _setBusy(true);
    _errorMessage = null;
    try {
      await _userService.resubmitMitraProof(
        uid: user.uid,
        businessName: businessName,
        proofBytes: proofBytes,
      );
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      await _authService.sendPasswordResetEmail(email);
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengirim tautan reset password.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
  }) async {
    final user = _currentUser;
    if (user == null) return false;
    _setBusy(true);
    _errorMessage = null;
    try {
      await _userService.updateProfile(
        uid: user.uid,
        name: name,
        phone: phone,
      );
      _currentUser = user.copyWith(
        name: name.trim(),
        phone: phone.trim(),
        updatedAt: DateTime.now(),
      );
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> uploadAvatar(File file) async {
    final user = _currentUser;
    if (user == null) return false;
    _setBusy(true);
    _errorMessage = null;
    try {
      final url = await _userService.uploadAvatar(uid: user.uid, file: file);
      await _userService.updateProfile(
        uid: user.uid,
        name: user.name,
        phone: user.phone,
        photoUrl: url,
      );
      _currentUser = user.copyWith(photoUrl: url, updatedAt: DateTime.now());
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _setBusy(true);
    try {
      _profileSub?.cancel();
      _profileSub = null;
      await _authService.signOut();
      _currentUser = null;
      _errorMessage = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  void _watchProfileLive(String uid) {
    _profileSub?.cancel();
    _profileSub = _userService.watchUser(uid).listen((updated) {
      if (updated == null || !updated.hasValidRole) return;
      _currentUser = updated;
      _status = _statusForProfile(updated);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
