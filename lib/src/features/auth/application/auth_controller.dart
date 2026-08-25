import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';

class AuthUser {
  const AuthUser({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'password': password,
    };
  }
}

class AuthState {
  const AuthState({
    required this.user,
    required this.loggedIn,
  });

  final AuthUser? user;
  final bool loggedIn;

  AuthState copyWith({
    AuthUser? user,
    bool? loggedIn,
  }) {
    return AuthState(
      user: user ?? this.user,
      loggedIn: loggedIn ?? this.loggedIn,
    );
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  static const _userKey = 'auth_user';
  static const _loggedInKey = 'auth_logged_in';

  @override
  AuthState build() {
    final storage = ref.read(localStorageServiceProvider);
    final userJson = storage.getJson(_userKey);
    return AuthState(
      user: userJson == null ? null : AuthUser.fromJson(userJson),
      loggedIn: storage.getString(_loggedInKey) == 'true',
    );
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedName.length < 2) return 'Enter your full name';
    if (!_validEmail(trimmedEmail)) return 'Enter a valid email';
    if (password.length < 6) return 'Password must be at least 6 characters';

    final user = AuthUser(
      name: trimmedName,
      email: trimmedEmail,
      password: password,
    );
    state = AuthState(user: user, loggedIn: true);
    final storage = ref.read(localStorageServiceProvider);
    await storage.setJson(_userKey, user.toJson());
    await storage.setString(_loggedInKey, 'true');
    return null;
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final user = state.user;
    final trimmedEmail = email.trim().toLowerCase();
    if (!_validEmail(trimmedEmail)) return 'Enter a valid email';
    if (password.isEmpty) return 'Enter password';
    if (user == null) return 'Create an account first';
    if (user.email != trimmedEmail || user.password != password) {
      return 'Email or password is incorrect';
    }

    state = state.copyWith(loggedIn: true);
    await ref.read(localStorageServiceProvider).setString(_loggedInKey, 'true');
    return null;
  }

  Future<void> logout() async {
    state = state.copyWith(loggedIn: false);
    await ref
        .read(localStorageServiceProvider)
        .setString(_loggedInKey, 'false');
  }

  bool _validEmail(String email) {
    return email.contains('@') && email.contains('.');
  }
}
