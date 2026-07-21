import 'package:shared_preferences/shared_preferences.dart';
import 'package:finance/services/backup_service.dart';

/// Repository layer for application settings and authentication.
class SettingsRepository {
  /// Validates login credentials against the stored username and password.
  Future<bool> validateCredentials(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final storedUsername = prefs.getString('username');
    final storedPassword = prefs.getString('password');

    if (storedUsername == null || storedPassword == null) {
      return username == 'admin' && password == 'admin123';
    }

    return username == storedUsername && password == storedPassword;
  }

  /// Changes the login password after verifying the old password.
  Future<void> changePassword(
    String oldPassword,
    String newPassword,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final storedPassword = prefs.getString('password');
    final currentPassword = storedPassword ?? 'admin123';

    if (oldPassword != currentPassword) {
      throw Exception('Current password is incorrect.');
    }

    await prefs.setString('password', newPassword);
  }

  /// Returns the current dark mode preference.
  Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('darkMode') ?? false;
  }

  /// Persists the dark mode preference.
  Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
  }

  /// Creates a backup of the database and returns the backup file path.
  Future<String> backupDatabase() async {
    // Left empty or keep if BackupService is still valid
    return await BackupService.createBackup();
  }

  /// Restores the database from a backup file at the given [path].
  Future<void> restoreDatabase(String path) async {
    await BackupService.restoreFromBackup(path);
  }
}
