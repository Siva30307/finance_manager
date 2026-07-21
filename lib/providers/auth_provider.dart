import 'package:finance/repository/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// -----------------------------------------------------------------------------
// Auth State
// -----------------------------------------------------------------------------

/// Immutable state class representing the current authentication status.
class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.error,
  });

  /// Creates a copy of this state with optional field overrides.
  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// -----------------------------------------------------------------------------
// Auth Notifier
// -----------------------------------------------------------------------------

/// StateNotifier managing authentication state transitions.
///
/// Handles login/logout flows, delegating credential validation to the
/// SettingsRepository. Error messages are surfaced through the AuthState
/// so the UI can display them without try/catch boilerplate.
class AuthNotifier extends StateNotifier<AuthState> {
  final SettingsRepository _settingsRepository;

  AuthNotifier({SettingsRepository? settingsRepository})
      : _settingsRepository = settingsRepository ?? SettingsRepository(),
        super(const AuthState());

  /// Attempts to authenticate with the given [username] and [password].
  ///
  /// Sets isLoading to true during validation, then transitions to
  /// isAuthenticated on success or sets an error message on failure.
  Future<void> login(String username, String password) async {
    // Clear any previous error and show loading state.
    state = state.copyWith(isLoading: true, error: null);

    try {
      // Validate against stored credentials.
      final isValid = await _settingsRepository.validateCredentials(
        username,
        password,
      );

      if (isValid) {
        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          isAuthenticated: false,
          isLoading: false,
          error: 'Invalid username or password.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isAuthenticated: false,
        isLoading: false,
        error: 'Login failed: ${e.toString()}',
      );
    }
  }

  /// Logs the user out by resetting the authentication state.
  void logout() {
    state = const AuthState(
      isAuthenticated: false,
      isLoading: false,
      error: null,
    );
  }
}

// -----------------------------------------------------------------------------
// Providers
// -----------------------------------------------------------------------------

/// Provides the SettingsRepository instance for dependency injection.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

/// Provides the authentication state and exposes login/logout actions.
///
/// Usage in UI:
/// ```dart
/// final authState = ref.watch(authStateProvider);
/// ref.read(authStateProvider.notifier).login('admin', 'password');
/// ref.read(authStateProvider.notifier).logout();
/// ```
final authStateProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  return AuthNotifier(settingsRepository: settingsRepo);
});
