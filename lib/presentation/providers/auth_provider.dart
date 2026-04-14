import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Auth State ────────────────────────────────────────────────────────────────
class AuthState {
  final bool isLoggedIn;
  final String? userEmail;
  final String? userRole;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.isLoggedIn = false,
    this.userEmail,
    this.userRole,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    String? userEmail,
    String? userRole,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      userEmail: userEmail ?? this.userEmail,
      userRole: userRole ?? this.userRole,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// ── Mock user credentials (replace with real API when backend is ready) ────────
const _mockUsers = {
  'admin@textile.com': {'password': 'Admin123!', 'role': 'admin'},
  'user@textile.com': {'password': 'User123!', 'role': 'user'},
};

// ── Auth Notifier ─────────────────────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('userEmail');
    final role = prefs.getString('userRole');
    if (email != null && role != null) {
      state = AuthState(isLoggedIn: true, userEmail: email, userRole: role);
    }
  }

  /// Returns true on success, false on failure.
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    // Simulate network delay (remove when real API is available)
    await Future.delayed(const Duration(seconds: 1));

    final user = _mockUsers[email.trim().toLowerCase()];
    if (user != null && user['password'] == password) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userEmail', email);
      await prefs.setString('userRole', user['role']!);

      state = AuthState(
        isLoggedIn: true,
        userEmail: email,
        userRole: user['role'],
        isLoading: false,
      );
      return true;
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Email ou mot de passe incorrect.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userEmail');
    await prefs.remove('userRole');
    state = const AuthState();
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);

/// Convenience — true when the current user is an admin
final isAdminProvider = Provider<bool>(
  (ref) => ref.watch(authProvider).userRole == 'admin',
);
