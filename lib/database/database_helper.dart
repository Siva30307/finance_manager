import 'dart:async';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';
import '../models/dashboard_stats.dart';
import '../models/payment.dart';

/// Singleton SQLite database helper for the Weekly Collection Manager.
///
/// Provides full CRUD operations for customers, payments, and application
/// settings. All public methods are asynchronous and use parameterised
/// queries to prevent SQL injection.
class DatabaseHelper {
  // ---------------------------------------------------------------------------
  // Singleton
  // ---------------------------------------------------------------------------

  DatabaseHelper._internal();

  /// The single shared instance of [DatabaseHelper].
  static final DatabaseHelper instance = DatabaseHelper._internal();

  /// Factory constructor that always returns the singleton [instance].
  factory DatabaseHelper() => instance;

  static Database? _database;

  /// Returns the open [Database], initialising it on first access.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  static const String _dbName = 'weekly_collection.db';
  static const int _dbVersion = 2;

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        // Enable foreign-key enforcement.
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  /// Creates all tables and seeds default data.
  Future<void> _onCreate(Database db, int version) async {
    // -- Customers table
    await db.execute('''
      CREATE TABLE customers (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT    NOT NULL,
        phone         TEXT    NOT NULL,
        address       TEXT    NOT NULL,
        loanAmount    REAL    NOT NULL,
        weeklyAmount  REAL    NOT NULL,
        startDate     TEXT    NOT NULL,
        totalWeeks    INTEGER NOT NULL,
        paidAmount    REAL    NOT NULL DEFAULT 0.0,
        balanceAmount REAL    NOT NULL DEFAULT 0.0,
        status        TEXT    NOT NULL DEFAULT 'Active',
        status        TEXT    NOT NULL DEFAULT 'Active',
        profilePhoto  TEXT,
        createdAt     TEXT    NOT NULL,
        paidWeeks     TEXT    NOT NULL DEFAULT '[]',
        pendingWeeks  TEXT    NOT NULL DEFAULT '[]',
        extensionDays INTEGER NOT NULL DEFAULT 0,
        extensionReason TEXT,
        adjustedAmount  REAL
      )
    ''');

    // -- Payments table
    await db.execute('''
      CREATE TABLE payments (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        customerId  INTEGER NOT NULL,
        weekNumbers TEXT    NOT NULL DEFAULT '[]',
        paymentDate TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        paymentMode TEXT    NOT NULL,
        remarks     TEXT,
        createdAt   TEXT    NOT NULL,
        FOREIGN KEY (customerId) REFERENCES customers (id)
          ON DELETE CASCADE
      )
    ''');

    // -- Settings table (key-value store)
    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // -- Indexes for performance
    await db.execute(
        'CREATE INDEX idx_payments_customer ON payments (customerId)');
    await db.execute(
        'CREATE INDEX idx_payments_date ON payments (paymentDate)');
    await db.execute(
        'CREATE INDEX idx_customers_status ON customers (status)');

    // -- Seed default credentials
    await db.insert('settings', {'key': 'username', 'value': 'admin'});
    await db.insert('settings', {'key': 'password', 'value': 'admin123'});
    await db.insert('settings', {'key': 'dark_mode', 'value': 'false'});
  }

  /// Handles database upgrades from older versions.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add missing columns to customers table
      await db.execute('ALTER TABLE customers ADD COLUMN paidWeeks TEXT NOT NULL DEFAULT "[]"');
      await db.execute('ALTER TABLE customers ADD COLUMN pendingWeeks TEXT NOT NULL DEFAULT "[]"');
      await db.execute('ALTER TABLE customers ADD COLUMN extensionDays INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE customers ADD COLUMN extensionReason TEXT');
      await db.execute('ALTER TABLE customers ADD COLUMN adjustedAmount REAL');
      
      // Add missing column to payments table and migrate data
      await db.execute('ALTER TABLE payments ADD COLUMN weekNumbers TEXT NOT NULL DEFAULT "[]"');
      // Convert existing weekNumber integer to JSON array string
      await db.execute('UPDATE payments SET weekNumbers = "[" || weekNumber || "]" WHERE weekNumber IS NOT NULL');
    }
  }

  /// Completely wipes all data from customers and payments tables.
  /// (Settings are preserved).
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('payments');
      await txn.delete('customers');
    });
  }

  // =========================================================================
  // CUSTOMERS
  // =========================================================================

  /// Inserts a new customer and returns the generated row ID.
  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    return db.insert('customers', customer.toMap());
  }

  /// Updates an existing customer identified by [customer.id].
  ///
  /// Returns the number of rows affected (should be 1).
  Future<int> updateCustomer(Customer customer) async {
    final db = await database;
    return db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  /// Permanently deletes the customer with the given [id] and all
  /// associated payments (via ON DELETE CASCADE).
  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  /// Fetches a single customer by [id], or `null` if not found.
  Future<Customer?> getCustomer(int id) async {
    final db = await database;
    final maps = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Customer.fromMap(maps.first);
  }

  /// Returns all customers, ordered by [createdAt] descending.
  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final maps = await db.query('customers', orderBy: 'createdAt DESC');
    return maps.map((m) => Customer.fromMap(m)).toList();
  }

  /// Searches and filters customers with optional pagination.
  ///
  /// - [searchQuery]: partial match on name or phone (case-insensitive).
  /// - [statusFilter]: exact match on the `status` column.
  /// - [sortBy]: column to sort by (defaults to `createdAt`).
  /// - [ascending]: sort direction.
  /// - [limit] / [offset]: pagination controls.
  Future<List<Customer>> getCustomersFiltered({
    String? searchQuery,
    String? statusFilter,
    String sortBy = 'createdAt',
    bool ascending = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final db = await database;

    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClauses.add('(name LIKE ? OR phone LIKE ?)');
      whereArgs.add('%$searchQuery%');
      whereArgs.add('%$searchQuery%');
    }

    if (statusFilter != null && statusFilter.isNotEmpty) {
      whereClauses.add('status = ?');
      whereArgs.add(statusFilter);
    }

    final String? whereString =
        whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    final String orderDir = ascending ? 'ASC' : 'DESC';

    final maps = await db.query(
      'customers',
      where: whereString,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: '$sortBy $orderDir',
      limit: limit,
      offset: offset,
    );

    return maps.map((m) => Customer.fromMap(m)).toList();
  }

  /// Returns the total count of customers matching the given filters.
  ///
  /// Useful for calculating total pages in paginated views.
  Future<int> getCustomerCount({
    String? searchQuery,
    String? statusFilter,
  }) async {
    final db = await database;

    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClauses.add('(name LIKE ? OR phone LIKE ?)');
      whereArgs.add('%$searchQuery%');
      whereArgs.add('%$searchQuery%');
    }

    if (statusFilter != null && statusFilter.isNotEmpty) {
      whereClauses.add('status = ?');
      whereArgs.add(statusFilter);
    }

    final String whereString =
        whereClauses.isNotEmpty ? whereClauses.join(' AND ') : '1=1';

    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM customers WHERE $whereString',
      whereArgs.isNotEmpty ? whereArgs : null,
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // =========================================================================
  // PAYMENTS
  // =========================================================================

  /// Inserts a new payment and automatically updates the customer's
  /// [paidAmount], [balanceAmount], and [status].
  ///
  /// Returns the generated payment row ID.
  Future<int> insertPayment(Payment payment) async {
    final db = await database;

    return db.transaction<int>((txn) async {
      // Insert the payment record.
      final paymentId = await txn.insert('payments', payment.toMap());

      // Update customer aggregates.
      await txn.rawUpdate('''
        UPDATE customers
        SET paidAmount    = paidAmount + ?,
            balanceAmount = loanAmount - (paidAmount + ?),
            status        = CASE
                              WHEN (paidAmount + ?) >= loanAmount THEN 'Completed'
                              ELSE status
                            END
        WHERE id = ?
      ''', [payment.amount, payment.amount, payment.amount, payment.customerId]);

      return paymentId;
    });
  }

  /// Updates an existing payment and recalculates customer aggregates.
  Future<int> updatePayment(Payment payment) async {
    final db = await database;

    return db.transaction<int>((txn) async {
      // Fetch the original payment to compute the delta.
      final oldRows = await txn.query(
        'payments',
        where: 'id = ?',
        whereArgs: [payment.id],
        limit: 1,
      );

      if (oldRows.isEmpty) return 0;

      final double oldAmount = (oldRows.first['amount'] as num).toDouble();
      final double delta = payment.amount - oldAmount;

      // Update the payment row.
      final count = await txn.update(
        'payments',
        payment.toMap(),
        where: 'id = ?',
        whereArgs: [payment.id],
      );

      // Adjust customer aggregates by the delta.
      if (delta != 0) {
        await txn.rawUpdate('''
          UPDATE customers
          SET paidAmount    = paidAmount + ?,
              balanceAmount = loanAmount - (paidAmount + ?),
              status        = CASE
                                WHEN (paidAmount + ?) >= loanAmount THEN 'Completed'
                                ELSE CASE WHEN status = 'Completed' THEN 'Active' ELSE status END
                              END
          WHERE id = ?
        ''', [delta, delta, delta, payment.customerId]);
      }

      return count;
    });
  }

  /// Deletes a payment and reverses its effect on the customer's totals.
  Future<int> deletePayment(int paymentId) async {
    final db = await database;

    return db.transaction<int>((txn) async {
      // Fetch the payment to know the amount to reverse.
      final rows = await txn.query(
        'payments',
        where: 'id = ?',
        whereArgs: [paymentId],
        limit: 1,
      );

      if (rows.isEmpty) return 0;

      final double amount = (rows.first['amount'] as num).toDouble();
      final int customerId = rows.first['customerId'] as int;

      // Delete the payment.
      final count = await txn.delete(
        'payments',
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      // Reverse customer aggregates.
      await txn.rawUpdate('''
        UPDATE customers
        SET paidAmount    = MAX(0, paidAmount - ?),
            balanceAmount = loanAmount - MAX(0, paidAmount - ?),
            status        = CASE
                              WHEN status = 'Completed' THEN 'Active'
                              ELSE status
                            END
        WHERE id = ?
      ''', [amount, amount, customerId]);

      return count;
    });
  }

  /// Returns all payments for a given [customerId], newest first.
  Future<List<Payment>> getPaymentsForCustomer(int customerId) async {
    final db = await database;
    final maps = await db.query(
      'payments',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'paymentDate DESC',
    );
    return maps.map((m) => Payment.fromMap(m)).toList();
  }

  /// Returns all payments with the customer name joined in,
  /// ordered by [paymentDate] descending.
  Future<List<Payment>> getAllPayments({int limit = 50, int offset = 0}) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT p.*, c.name AS customerName
      FROM payments p
      INNER JOIN customers c ON p.customerId = c.id
      ORDER BY p.paymentDate DESC, p.createdAt DESC
      LIMIT ? OFFSET ?
    ''', [limit, offset]);
    return maps.map((m) => Payment.fromMap(m)).toList();
  }

  /// Returns the [count] most recent payments with customer names.
  Future<List<Payment>> getRecentPayments({int count = 10}) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT p.*, c.name AS customerName
      FROM payments p
      INNER JOIN customers c ON p.customerId = c.id
      ORDER BY p.paymentDate DESC, p.createdAt DESC
      LIMIT ?
    ''', [count]);
    return maps.map((m) => Payment.fromMap(m)).toList();
  }

  // =========================================================================
  // AGGREGATION QUERIES
  // =========================================================================

  /// Retrieves all payments within a given date range (inclusive).
  Future<List<Payment>> getPaymentsByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

    final maps = await db.rawQuery('''
      SELECT p.*, c.name AS customerName
      FROM payments p
      INNER JOIN customers c ON p.customerId = c.id
      WHERE p.paymentDate >= ? AND p.paymentDate <= ?
      ORDER BY p.paymentDate DESC, p.createdAt DESC
    ''', [startStr, endStr]);
    
    return maps.map((m) => Payment.fromMap(m)).toList();
  }

  /// Total amount collected on the given [date] (defaults to today).
  Future<double> getDailyTotal([DateTime? date]) async {
    final db = await database;
    final target = date ?? DateTime.now();
    final dateStr = _dateOnly(target);

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0.0) AS total
      FROM payments
      WHERE DATE(paymentDate) = ?
    ''', [dateStr]);

    return (result.first['total'] as num).toDouble();
  }

  /// Total amount collected in the calendar week containing [date]
  /// (Monday through Sunday). Defaults to the current week.
  Future<double> getWeeklyTotal([DateTime? date]) async {
    final db = await database;
    final target = date ?? DateTime.now();

    // Calculate Monday of the target week.
    final monday = target.subtract(Duration(days: target.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0.0) AS total
      FROM payments
      WHERE DATE(paymentDate) BETWEEN ? AND ?
    ''', [_dateOnly(monday), _dateOnly(sunday)]);

    return (result.first['total'] as num).toDouble();
  }

  /// Total amount collected in the calendar month containing [date].
  /// Defaults to the current month.
  Future<double> getMonthlyTotal([DateTime? date]) async {
    final db = await database;
    final target = date ?? DateTime.now();

    final firstDay = DateTime(target.year, target.month, 1);
    final lastDay = DateTime(target.year, target.month + 1, 0);

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0.0) AS total
      FROM payments
      WHERE DATE(paymentDate) BETWEEN ? AND ?
    ''', [_dateOnly(firstDay), _dateOnly(lastDay)]);

    return (result.first['total'] as num).toDouble();
  }

  // =========================================================================
  // DASHBOARD
  // =========================================================================

  /// Builds a [DashboardStats] snapshot from the current database state.
  Future<DashboardStats> getDashboardStats() async {
    final db = await database;

    // -- Total & active customers
    final totalResult = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM customers');
    final totalCustomers = Sqflite.firstIntValue(totalResult) ?? 0;

    final activeResult = await db.rawQuery(
        "SELECT COUNT(*) AS cnt FROM customers WHERE status = 'Active'");
    final activeCustomers = Sqflite.firstIntValue(activeResult) ?? 0;

    // -- Today's collection
    final todayCollection = await getDailyTotal();

    // -- This week's collection
    final weekCollection = await getWeeklyTotal();

    // -- Total outstanding
    final outstandingResult = await db.rawQuery(
        "SELECT COALESCE(SUM(balanceAmount), 0.0) AS total "
        "FROM customers WHERE status = 'Active'");
    final totalOutstanding =
        (outstandingResult.first['total'] as num).toDouble();

    // -- Customers due today
    final customersDueToday = await getCustomersDueToday();

    // -- Pending (overdue) customers count
    final pendingCustomers = customersDueToday.length;

    // -- Recent payments
    final recentPayments = await getRecentPayments(count: 10);

    return DashboardStats(
      totalCustomers: totalCustomers,
      activeCustomers: activeCustomers,
      todayCollection: todayCollection,
      weekCollection: weekCollection,
      pendingCustomers: pendingCustomers,
      totalOutstanding: totalOutstanding,
      recentPayments: recentPayments,
      customersDueToday: customersDueToday,
    );
  }

  /// Returns active customers whose next weekly payment is due today
  /// or is overdue.
  ///
  /// The "due" calculation is done in Dart after fetching all active
  /// customers, since the next-due-date depends on [paidAmount] and
  /// [weeklyAmount] arithmetic that is awkward to express in SQL.
  Future<List<Customer>> getCustomersDueToday() async {
    final db = await database;
    final maps = await db.query(
      'customers',
      where: "status = 'Active'",
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return maps
        .map((m) => Customer.fromMap(m))
        .where((c) {
          final dueDate = c.nextDueDate;
          final dueDateOnly =
              DateTime(dueDate.year, dueDate.month, dueDate.day);
          return dueDateOnly.compareTo(today) <= 0;
        })
        .toList();
  }

  // =========================================================================
  // SETTINGS
  // =========================================================================

  /// Retrieves the value for the given settings [key], or `null` if
  /// not found.
  Future<String?> getSetting(String key) async {
    final db = await database;
    final maps = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return maps.first['value'] as String?;
  }

  /// Inserts or updates the settings [key] with the given [value].
  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Validates login credentials against the stored settings.
  ///
  /// Returns `true` if both [username] and [password] match.
  Future<bool> validateLogin(String username, String password) async {
    final storedUser = await getSetting('username');
    final storedPass = await getSetting('password');
    return storedUser == username && storedPass == password;
  }

  // =========================================================================
  // UTILITIES
  // =========================================================================

  /// Closes the database connection and resets the singleton reference.
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  /// Formats a [DateTime] to an ISO-8601 date-only string (`yyyy-MM-dd`).
  String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}
