import 'package:finance/models/dashboard_stats.dart';
import 'package:finance/providers/customer_provider.dart';
import 'package:finance/providers/payment_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// -----------------------------------------------------------------------------
// Dashboard Stats Provider
// -----------------------------------------------------------------------------

final dashboardStatsProvider =
    FutureProvider.autoDispose<DashboardStats>((ref) async {
  final customerRepo = ref.watch(customerRepositoryProvider);
  final paymentRepo = ref.watch(paymentRepositoryProvider);

  final customers = await customerRepo.getCustomers();
  final activeCustomers = customers.where((c) => c.status.toLowerCase() == 'active').toList();

  final todayCollection = await paymentRepo.getTodayCollection();
  final weekCollection = await paymentRepo.getWeekCollection();

  final customersDueToday = activeCustomers.where((c) {
    final today = DateTime.now();
    final dueDate = c.nextDueDate;
    return c.isOverdue || (dueDate.year == today.year && dueDate.month == today.month && dueDate.day == today.day);
  }).toList();

  final pendingCustomers = customersDueToday.length;

  double totalOutstanding = 0.0;
  for (var c in activeCustomers) {
    totalOutstanding += c.balanceAmount;
  }

  final recentPayments = await paymentRepo.getRecentPayments();

  return DashboardStats(
    totalCustomers: customers.length,
    activeCustomers: activeCustomers.length,
    todayCollection: todayCollection,
    weekCollection: weekCollection,
    pendingCustomers: pendingCustomers,
    totalOutstanding: totalOutstanding,
    recentPayments: recentPayments,
    customersDueToday: customersDueToday,
  );
});

final todayCollectionProvider =
    FutureProvider.autoDispose<double>((ref) async {
  final stats = await ref.watch(dashboardStatsProvider.future);
  return stats.todayCollection;
});

final pendingCustomersCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  final stats = await ref.watch(dashboardStatsProvider.future);
  return stats.pendingCustomers;
});
