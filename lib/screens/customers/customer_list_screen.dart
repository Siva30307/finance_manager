import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finance/providers/customer_provider.dart';
import 'package:finance/core/routes.dart';
import 'package:finance/core/constants.dart';
import 'package:finance/widgets/customer_card.dart';
import 'package:finance/widgets/empty_state.dart';
import 'package:finance/providers/route_provider.dart';

/// Customer list screen with search, filter, and pull-to-refresh.
///
/// Uses [filteredCustomersProvider] which reacts to both
/// [customerSearchProvider] and [customerFilterProvider]
/// for real-time filtering.
class CustomerListScreen extends ConsumerWidget {
  const CustomerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(filteredCustomersProvider);
    final searchQuery = ref.watch(customerSearchProvider);
    final activeFilter = ref.watch(customerFilterProvider);
    final activeLocationFilter = ref.watch(customerLocationFilterProvider);
    final routesAsync = ref.watch(allRoutesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Customers',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (value) {
                ref.read(customerSearchProvider.notifier).state = value;
              },
              decoration: InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: const Icon(Icons.search, size: 22),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          ref.read(customerSearchProvider.notifier).state =
                              '';
                        },
                      )
                    : null,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
              ),
            ),
          ),
          
          // Location Dropdown Filter
          routesAsync.when(
            data: (routes) {
              final Set<String> uniqueLocations = {};
              for (var route in routes) {
                uniqueLocations.addAll(route.locations);
              }
              final sortedLocations = uniqueLocations.toList()..sort();
              

              
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: DropdownButtonFormField<String?>(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.location_on, size: 20),
                    hintText: 'Filter by Location',
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  isExpanded: true,
                  initialValue: activeLocationFilter,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All Locations'),
                    ),
                    ...sortedLocations.map((loc) {
                      return DropdownMenuItem(
                        value: loc,
                        child: Text(loc),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    ref.read(customerLocationFilterProvider.notifier).state = val;
                  },
                ),
              );
            },
            loading: () => _buildEmptyLocationDropdown(theme),
            error: (err, stack) => _buildEmptyLocationDropdown(theme),
          ),

          // Filter chips row
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterChip(
                  context,
                  ref,
                  label: 'All',
                  value: null,
                  activeFilter: activeFilter,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Active',
                  value: AppConstants.statusActive,
                  activeFilter: activeFilter,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Completed',
                  value: AppConstants.statusCompleted,
                  activeFilter: activeFilter,
                  color: Colors.blue,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  ref,
                  label: 'Defaulted',
                  value: AppConstants.statusDefaulted,
                  activeFilter: activeFilter,
                  color: Colors.red,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // Customer list
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(filteredCustomersProvider);
              },
              child: customersAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          size: 48,
                          color: theme.colorScheme.error),
                      const SizedBox(height: 12),
                      Text('Failed to load customers',
                          style: theme.textTheme.titleMedium),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                        onPressed: () =>
                            ref.invalidate(filteredCustomersProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (customers) {
                  if (customers.isEmpty) {
                    return ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.4,
                          child: EmptyState(
                            title: 'No Customers Found',
                            subtitle: searchQuery.isNotEmpty
                                ? 'Try a different search term'
                                : 'Add your first customer to get started',
                            icon: Icons.people_outline,
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 80),
                    itemCount: customers.length,
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      return CustomerCard(
                        customer: customer,
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.customerDetail,
                            arguments: customer.id,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.of(context)
              .pushNamed(AppRoutes.addCustomer);
          if (result == true) {
            ref.invalidate(filteredCustomersProvider);
          }
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Add Customer'),
      ),
    );
  }

  /// Builds a filter chip that updates [customerFilterProvider].
  Widget _buildFilterChip(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required String? value,
    required String? activeFilter,
    Color? color,
  }) {
    final isSelected = activeFilter == value;
    final theme = Theme.of(context);

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        ref.read(customerFilterProvider.notifier).state =
            selected ? value : null;
      },
      selectedColor: color?.withValues(alpha: 0.15) ??
          theme.colorScheme.primaryContainer,
      checkmarkColor: color ?? theme.colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? (color ?? theme.colorScheme.primary)
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? (color?.withValues(alpha: 0.4) ??
                  theme.colorScheme.primary.withValues(alpha: 0.4))
              : theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  Widget _buildEmptyLocationDropdown(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: DropdownButtonFormField<String?>(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.location_on, size: 20),
          hintText: 'Filter by Location',
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        isExpanded: true,
        initialValue: null,
        items: const [
          DropdownMenuItem(
            value: null,
            child: Text('All Locations'),
          ),
        ],
        onChanged: null,
      ),
    );
  }
}
