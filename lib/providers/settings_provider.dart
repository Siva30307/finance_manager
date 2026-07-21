import 'package:finance/repository/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// -----------------------------------------------------------------------------
// Dark Mode Notifier
// -----------------------------------------------------------------------------

/// StateNotifier that manages the app's dark mode toggle.
///
/// On construction, it asynchronously loads the persisted preference
/// from the database. Changes are immediately reflected in the state
/// and persisted back to the database for next launch.
class DarkModeNotifier extends StateNotifier<bool> {
  final SettingsRepository _settingsRepository;

  DarkModeNotifier({SettingsRepository? settingsRepository})
      : _settingsRepository = settingsRepository ?? SettingsRepository(),
        super(false) {
    // Load the saved preference when the notifier is first created.
    _loadFromDatabase();
  }

  /// Loads the dark mode preference from the database.
  ///
  /// Called once during initialization. If the value hasn't been set,
  /// defaults to false (light mode).
  Future<void> _loadFromDatabase() async {
    try {
      final isDark = await _settingsRepository.isDarkMode();
      if (mounted) {
        state = isDark;
      }
    } catch (_) {
      // If loading fails (e.g., database not ready), keep default light mode.
    }
  }

  /// Toggles dark mode on or off and persists the choice.
  Future<void> toggle() async {
    final newValue = !state;
    state = newValue;
    await _settingsRepository.setDarkMode(newValue);
  }

  /// Explicitly sets dark mode to the given [value] and persists it.
  Future<void> setDarkMode(bool value) async {
    state = value;
    await _settingsRepository.setDarkMode(value);
  }
}

// -----------------------------------------------------------------------------
// Providers
// -----------------------------------------------------------------------------

/// Provides the dark mode state and toggle/set actions.
///
/// Usage in UI:
/// ```dart
/// // Read current state:
/// final isDark = ref.watch(darkModeProvider);
///
/// // Toggle:
/// ref.read(darkModeProvider.notifier).toggle();
///
/// // Set explicitly:
/// ref.read(darkModeProvider.notifier).setDarkMode(true);
/// ```
///
/// In the MaterialApp, use this provider to switch between light and dark themes:
/// ```dart
/// final isDark = ref.watch(darkModeProvider);
/// MaterialApp(
///   themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
///   ...
/// )
/// ```
final darkModeProvider =
    StateNotifierProvider<DarkModeNotifier, bool>((ref) {
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  return DarkModeNotifier(settingsRepository: settingsRepo);
});

/// Provides the SettingsRepository instance.
///
/// Shared with auth_provider.dart — if auth_provider is imported alongside
/// this file, Riverpod will use the same provider instance.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});
