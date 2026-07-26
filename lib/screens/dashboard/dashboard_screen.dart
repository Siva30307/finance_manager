import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:finance/providers/dashboard_provider.dart';
import 'package:finance/providers/route_provider.dart';
import 'package:finance/core/routes.dart';
import 'package:finance/core/constants.dart';
import 'package:finance/widgets/stat_card.dart';
import 'package:finance/widgets/customer_card.dart';
import 'package:finance/widgets/payment_tile.dart';

/// Dashboard screen showing an overview of business stats,
/// customers due today, and recent payment activity.
///
/// Uses [dashboardStatsProvider] to load all dashboard data.
/// Supports pull-to-refresh for live data updates.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardStatsProvider);
    final todayRouteAsync = ref.watch(todayRouteProvider);
    final theme = Theme.of(context);
    final currencyFormat = NumberFormat('#,##,###.##', 'en_IN');

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No new notifications'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardStatsProvider);
          ref.invalidate(todayRouteProvider);
        },
        child: dashboardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 48,
                    color: theme.colorScheme.error),
                const SizedBox(height: 12),
                Text('Failed to load dashboard',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(error.toString(),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () =>
                      ref.invalidate(dashboardStatsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (stats) {
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // Greeting section
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(
                    _getGreeting(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                
                // Today's Route
                todayRouteAsync.when(
                  data: (plan) {
                    final locationsStr = plan != null && plan.locations.isNotEmpty 
                        ? plan.locations.join(' \u2022 ') 
                        : 'No route defined for today';
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withAlpha((0.5 * 255).toInt()),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.colorScheme.primary.withAlpha((0.2 * 255).toInt())),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.map, size: 16, color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Text(
                                "Today's Route",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(locationsStr, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (err, stack) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),

                // Stats grid - 2 columns
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      StatCard(
                        title: 'Total Customers',
                        value: '${stats.totalCustomers}',
                        icon: Icons.people,
                        gradient: const [
                          Color(0xFF1565C0),
                          Color(0xFF42A5F5),
                        ],
                      ),
                      StatCard(
                        title: 'Active Customers',
                        value: '${stats.activeCustomers}',
                        icon: Icons.person_pin,
                        gradient: const [
                          Color(0xFF2E7D32),
                          Color(0xFF66BB6A),
                        ],
                      ),
                      StatCard(
                        title: "Today's Collection",
                        value:
                            '${AppConstants.currencySymbol}${currencyFormat.format(stats.todayCollection)}',
                        icon: Icons.today,
                        gradient: const [
                          Color(0xFFE65100),
                          Color(0xFFFF9800),
                        ],
                      ),
                      StatCard(
                        title: 'Weekly Collection',
                        value:
                            '${AppConstants.currencySymbol}${currencyFormat.format(stats.weekCollection)}',
                        icon: Icons.date_range,
                        gradient: const [
                          Color(0xFF6A1B9A),
                          Color(0xFFAB47BC),
                        ],
                      ),
                      StatCard(
                        title: 'Pending Customers',
                        value: '${stats.pendingCustomers}',
                        icon: Icons.pending_actions,
                        gradient: const [
                          Color(0xFFC62828),
                          Color(0xFFEF5350),
                        ],
                      ),
                      StatCard(
                        title: 'Outstanding Amount',
                        value:
                            '${AppConstants.currencySymbol}${currencyFormat.format(stats.totalOutstanding)}',
                        icon: Icons.account_balance,
                        gradient: const [
                          Color(0xFF00695C),
                          Color(0xFF26A69A),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Customers due today section
                _buildSectionHeader(
                  context,
                  'Customers Due Today',
                  Icons.schedule,
                  count: stats.customersDueToday.length,
                ),
                const SizedBox(height: 8),
                if (stats.customersDueToday.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'No customers due today 🎉',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ...stats.customersDueToday.take(5).map(
                        (customer) => CustomerCard(
                          customer: customer,
                          onTap: () {
                            Navigator.of(context).pushNamed(
                              AppRoutes.customerDetail,
                              arguments: customer.id,
                            );
                          },
                        ),
                      ),
                const SizedBox(height: 16),

                // Recent payments section
                _buildSectionHeader(
                  context,
                  'Recent Payments',
                  Icons.receipt_long,
                  count: stats.recentPayments.length,
                ),
                const SizedBox(height: 8),
                if (stats.recentPayments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'No recent payments',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ...stats.recentPayments.take(5).map(
                        (payment) => PaymentTile(payment: payment),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Builds a section header with title, icon, and optional count badge.
  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon, {
    int? count,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (count != null && count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Returns a time-appropriate greeting string.
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }
}
