import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Service for creating and restoring database backups.
///
/// Backups are stored in the app's documents directory under a
/// 'backups' subfolder with timestamped filenames for easy identification.
class BackupService {
  /// Timestamp format for backup filenames.
  static final _timestampFormat = DateFormat('yyyyMMdd_HHmmss');

  /// The database filename used by the app.
  static const _dbFileName = 'finance.db';

  // ---------------------------------------------------------------------------
  // Backup Creation
  // ---------------------------------------------------------------------------

  /// Creates a backup copy of the current database file.
  ///
  /// The backup is saved to the app's documents directory under a 'backups'
  /// folder with a filename like `finance_backup_20260717_143000.db`.
  ///
  /// Returns the absolute path to the created backup file.
  /// Throws [FileSystemException] if the database file does not exist or
  /// the backup directory cannot be created.
  static Future<String> createBackup() async {
    // Locate the current database file.
    final dbPath = await getDatabasesPath();
    final sourcePath = p.join(dbPath, _dbFileName);
    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists()) {
      throw FileSystemException(
        'Database file not found. Cannot create backup.',
        sourcePath,
      );
    }

    // Create the backups directory if it doesn't exist.
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDir.path, 'finance_backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    // Generate a timestamped filename for the backup.
    final timestamp = _timestampFormat.format(DateTime.now());
    final backupFileName = 'finance_backup_$timestamp.db';
    final backupPath = p.join(backupDir.path, backupFileName);

    // Copy the database file to the backup location.
    await sourceFile.copy(backupPath);

    return backupPath;
  }

  // ---------------------------------------------------------------------------
  // Backup Restoration
  // ---------------------------------------------------------------------------

  /// Restores the database from a backup file at the given [path].
  ///
  /// This operation:
  /// 1. Validates that the backup file exists.
  /// 2. Closes any open database connection by deleting the current DB.
  /// 3. Copies the backup file over the current database path.
  ///
  /// After calling this method, the app should restart or reinitialize
  /// the DatabaseHelper to pick up the restored data.
  ///
  /// Throws [FileSystemException] if the backup file does not exist.
  static Future<void> restoreFromBackup(String path) async {
    final backupFile = File(path);

    if (!await backupFile.exists()) {
      throw FileSystemException(
        'Backup file not found. Cannot restore.',
        path,
      );
    }

    // Locate the target database path.
    final dbPath = await getDatabasesPath();
    final targetPath = p.join(dbPath, _dbFileName);

    // Delete the existing database so sqflite releases any file locks.
    await deleteDatabase(targetPath);

    // Copy the backup file to the database location.
    await backupFile.copy(targetPath);
  }

  // ---------------------------------------------------------------------------
  // Backup Listing & Cleanup
  // ---------------------------------------------------------------------------

  /// Lists all available backup files, sorted newest first.
  ///
  /// Returns a list of [File] objects pointing to each backup.
  /// Returns an empty list if the backup directory does not exist.
  static Future<List<File>> listBackups() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(appDir.path, 'finance_backups'));

    if (!await backupDir.exists()) {
      return [];
    }

    final backupFiles = await backupDir
        .list()
        .where((entity) =>
            entity is File && entity.path.endsWith('.db'))
        .cast<File>()
        .toList();

    // Sort by modification time, newest first.
    backupFiles.sort((a, b) {
      final aStat = a.statSync();
      final bStat = b.statSync();
      return bStat.modified.compareTo(aStat.modified);
    });

    return backupFiles;
  }

  /// Deletes a specific backup file at the given [path].
  ///
  /// Returns true if the file was successfully deleted, false if it
  /// didn't exist.
  static Future<bool> deleteBackup(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
      return true;
    }
    return false;
  }

  /// Returns the backup directory path for display purposes.
  static Future<String> getBackupDirectoryPath() async {
    final appDir = await getApplicationDocumentsDirectory();
    return p.join(appDir.path, 'finance_backups');
  }
}
