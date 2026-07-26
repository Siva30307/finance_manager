import 'package:finance/models/customer.dart';
import 'package:finance/repository/customer_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finance/providers/dashboard_provider.dart';

// -----------------------------------------------------------------------------
// Repository Provider
// -----------------------------------------------------------------------------

/// Provides the CustomerRepository singleton for dependency injection.
final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository();
});

// -----------------------------------------------------------------------------
// Search & Filter State
// -----------------------------------------------------------------------------

/// Holds the current search text entered by the user.
/// Empty string means no search filter is active.
final customerSearchProvider = StateProvider<String>((ref) => '');

/// Holds the current status filter selection.
/// null means "show all", otherwise 'active', 'completed', or 'defaulted'.
final customerFilterProvider = StateProvider<String?>((ref) => null);

/// Holds the current location filter selection.
/// null means "show all".
final customerLocationFilterProvider = StateProvider<String?>((ref) => null);

// -----------------------------------------------------------------------------
// Customer List Providers
// -----------------------------------------------------------------------------

/// Parameters for customer list queries, used as the family key.
class CustomerListParams {
  final String? search;
  final String? statusFilter;

  const CustomerListParams({this.search, this.statusFilter});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomerListParams &&
        other.search == search &&
        other.statusFilter == statusFilter;
  }

  @override
  int get hashCode => Object.hash(search, statusFilter);
}

/// Fetches a list of customers filtered by search text and status.
///
/// This is a family provider keyed by [CustomerListParams], allowing
/// the UI to request different filtered views of the customer list.
final customerListProvider = FutureProvider.family
    .autoDispose<List<Customer>, CustomerListParams>((ref, params) async {
  final repo = ref.watch(customerRepositoryProvider);
  return await repo.getCustomers(
    search: params.search,
    statusFilter: params.statusFilter,
    // locationFilter: params.locationFilter, // Note: not currently in CustomerListParams
  );
});

/// Fetches a single customer by their ID.
///
/// Used on the customer detail screen to load full customer data.
/// Returns null if the customer does not exist.
final customerDetailProvider =
    FutureProvider.family.autoDispose<Customer?, String>((ref, id) async {
  final repo = ref.watch(customerRepositoryProvider);
  return await repo.getCustomerById(id);
});

/// Convenience provider that combines the current search and filter state
/// into a filtered customer list.
///
/// Automatically re-fetches whenever the search text or filter selection
/// changes. This is the primary provider the customer list screen should watch.
final filteredCustomersProvider =
    FutureProvider.autoDispose<List<Customer>>((ref) async {
  final search = ref.watch(customerSearchProvider);
  final filter = ref.watch(customerFilterProvider);
  final locationFilter = ref.watch(customerLocationFilterProvider);
  final repo = ref.watch(customerRepositoryProvider);

  return await repo.getCustomers(
    search: search.isEmpty ? null : search,
    statusFilter: filter,
    locationFilter: locationFilter,
  );
});

/// Fetches all active customers whose payments are due today or overdue.
final customersDueTodayProvider =
    FutureProvider.autoDispose<List<Customer>>((ref) async {
  final repo = ref.watch(customerRepositoryProvider);
  return await repo.getCustomersDueToday();
});

// -----------------------------------------------------------------------------
// Customer Mutation Notifier
// -----------------------------------------------------------------------------

/// State for tracking the result of customer add/update/delete operations.
class CustomerMutationState {
  final bool isLoading;
  final String? error;
  final bool isSuccess;

  const CustomerMutationState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
  });

  CustomerMutationState copyWith({
    bool? isLoading,
    String? error,
    bool? isSuccess,
  }) {
    return CustomerMutationState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

/// Notifier handling customer creation, updates, and deletion.
///
/// After each successful mutation, it invalidates the relevant providers
/// so the customer list and detail screens automatically refresh.
class CustomerMutationNotifier extends StateNotifier<CustomerMutationState> {
  final Ref _ref;
  final CustomerRepository _repo;

  CustomerMutationNotifier(this._ref, this._repo)
      : super(const CustomerMutationState());

  /// Adds a new customer to the database and refreshes the customer list.
  Future<String?> addCustomer(Customer customer) async {
    state = state.copyWith(isLoading: true, error: null, isSuccess: false);
    try {
      final id = await _repo.addCustomer(customer);
      state = state.copyWith(isLoading: false, isSuccess: true);
      _invalidateCustomerProviders();
      return id;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to add customer: ${e.toString()}',
      );
      return null;
    }
  }

  /// Updates an existing customer record and refreshes relevant providers.
  Future<bool> updateCustomer(Customer customer) async {
    state = state.copyWith(isLoading: true, error: null, isSuccess: false);
    try {
      await _repo.updateCustomer(customer);
      state = state.copyWith(isLoading: false, isSuccess: true);
      _invalidateCustomerProviders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update customer: ${e.toString()}',
      );
      return false;
    }
  }

  /// Deletes a customer by their [id] and refreshes the customer list.
  Future<bool> deleteCustomer(String id) async {
    state = state.copyWith(isLoading: true, error: null, isSuccess: false);
    try {
      await _repo.deleteCustomer(id);
      state = state.copyWith(isLoading: false, isSuccess: true);
      _invalidateCustomerProviders();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to delete customer: ${e.toString()}',
      );
      return false;
    }
  }

  /// Invalidates all customer-related providers to trigger a re-fetch.
  void _invalidateCustomerProviders() {
    _ref.invalidate(filteredCustomersProvider);
    _ref.invalidate(customerListProvider);
    _ref.invalidate(customerDetailProvider);
    _ref.invalidate(customersDueTodayProvider);
    _ref.invalidate(dashboardStatsProvider);
  }
}

/// Provides the customer mutation notifier for add/update/delete operations.
///
/// Usage:
/// ```dart
/// final notifier = ref.read(customerMutationProvider.notifier);
/// await notifier.addCustomer(newCustomer);
/// ```
final customerMutationProvider =
    StateNotifierProvider<CustomerMutationNotifier, CustomerMutationState>(
        (ref) {
  final repo = ref.watch(customerRepositoryProvider);
  return CustomerMutationNotifier(ref, repo);
});
