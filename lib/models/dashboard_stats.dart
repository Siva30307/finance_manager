import 'customer.dart';
import 'payment.dart';

/// Aggregated statistics displayed on the application's dashboard.
///
/// This class is a read-only snapshot of key metrics fetched from the
/// database. It is rebuilt each time the dashboard is opened or
/// refreshed.
class DashboardStats {
  /// Total number of customers in the system (all statuses).
  final int totalCustomers;

  /// Number of customers with `Active` status.
  final int activeCustomers;

  /// Total amount collected today (midnight to now).
  final double todayCollection;

  /// Total amount collected in the current calendar week (Mon–Sun).
  final double weekCollection;

  /// Number of active customers whose next payment is due or overdue.
  final int pendingCustomers;

  /// Sum of balance amounts across all active customers.
  final double totalOutstanding;

  /// The most recent payments (typically the last 10).
  final List<Payment> recentPayments;

  /// Active customers whose next payment is due today.
  final List<Customer> customersDueToday;

  /// Creates a [DashboardStats] instance with sensible defaults.
  const DashboardStats({
    this.totalCustomers = 0,
    this.activeCustomers = 0,
    this.todayCollection = 0.0,
    this.weekCollection = 0.0,
    this.pendingCustomers = 0,
    this.totalOutstanding = 0.0,
    this.recentPayments = const [],
    this.customersDueToday = const [],
  });

  /// Named factory that returns an empty stats object.
  ///
  /// Useful as a placeholder while data is loading.
  factory DashboardStats.empty() {
    return const DashboardStats();
  }

  @override
  String toString() =>
      'DashboardStats(total: $totalCustomers, active: $activeCustomers, '
      'todayCollection: $todayCollection, weekCollection: $weekCollection, '
      'pending: $pendingCustomers, outstanding: $totalOutstanding)';
}
