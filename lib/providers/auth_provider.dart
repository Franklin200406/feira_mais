import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../utils/firebase_errors.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService() {
    _sub = _service.authStateChanges.listen(
      _onAuthChanged,
      onError: (Object e) {
        error = translateError(e);
        initializing = false;
        notifyListeners();
      },
    );
  }

  final AuthService _service;
  StreamSubscription<User?>? _sub;

  User? user;
  AppUser? profile;
  bool isLoading = false;
  String? error;

  /// Verdadeiro até o Firebase informar o estado inicial de autenticação.
  bool initializing = true;

  bool get isLoggedIn => user != null;

  Future<void> _onAuthChanged(User? u) async {
    user = u;
    if (u == null) {
      profile = null;
    } else {
      await _loadProfile(u.uid);
    }
    initializing = false;
    notifyListeners();
  }

  Future<void> _loadProfile(String uid) async {
    try {
      profile = await _service.fetchProfile(uid);
    } catch (_) {
      // Perfil é complementar; falha aqui não impede o uso do app.
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      error = translateError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) {
    return _run(() => _service.signIn(email, password));
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(() async {
      await _service.register(name, email, phone, password);
      final uid = _service.currentUser?.uid;
      if (uid != null) await _loadProfile(uid);
    });
  }

  Future<bool> resetPassword(String email) {
    return _run(() => _service.sendPasswordReset(email));
  }

  Future<bool> logout() {
    return _run(() => _service.signOut());
  }

  Future<bool> updateProfile({required String name, required String phone}) {
    final uid = user?.uid;
    if (uid == null) return Future.value(false);
    return _run(() async {
      await _service.updateProfile(uid: uid, name: name, phone: phone);
      await _loadProfile(uid);
    });
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
