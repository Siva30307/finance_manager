import 'package:finance/models/payment.dart';
import 'package:finance/providers/customer_provider.dart';
import 'package:finance/providers/dashboard_provider.dart';
import 'package:finance/repository/payment_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// -----------------------------------------------------------------------------
// Repository Provider
// -----------------------------------------------------------------------------

/// Provides the PaymentRepository singleton for dependency injection.
final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository();
});

// -----------------------------------------------------------------------------
// Payment Query Providers
// -----------------------------------------------------------------------------

/// Fetches the payment history for a specific customer by their ID.
///
/// Returns a list of payments ordered by week number (newest first).
/// Automatically disposed when no longer listened to.
final paymentHistoryProvider =
    FutureProvider.family.autoDispose<List<Payment>, String>((ref, customerId) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return await repo.getPaymentHistory(customerId);
});

/// Fetches the most recent payments across all customers.
///
/// Used on the dashboard and recent activity screens.
final recentPaymentsProvider =
    FutureProvider.autoDispose<List<Payment>>((ref) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return await repo.getRecentPayments();
});

// -----------------------------------------------------------------------------
// Payment Recording Notifier
// -----------------------------------------------------------------------------

/// State for tracking the result of a payment recording operation.
class PaymentRecordState {
  final bool isLoading;
  final String? error;
  final bool isSuccess;

  const PaymentRecordState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
  });

  PaymentRecordState copyWith({
    bool? isLoading,
    String? error,
    bool? isSuccess,
  }) {
    return PaymentRecordState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

/// Notifier responsible for recording payments and cascading refreshes.
///
/// After a successful payment recording, this notifier invalidates:
/// - The payment history for the specific customer
/// - The recent payments list
/// - The filtered customer list (since paid/balance amounts change)
/// - The dashboard stats (since collection totals change)
class PaymentRecordNotifier extends StateNotifier<PaymentRecordState> {
  final Ref _ref;
  final PaymentRepository _repo;

  PaymentRecordNotifier(this._ref, this._repo)
      : super(const PaymentRecordState());

  /// Records a payment and refreshes all affected providers.
  ///
  /// Returns the auto-generated payment ID on success, or null on failure.
  /// The error message is available through the [PaymentRecordState.error] field.
  Future<String?> recordPayment(Payment payment) async {
    state = state.copyWith(isLoading: true, error: null, isSuccess: false);
    try {
      final paymentId = await _repo.recordPayment(payment);
      state = state.copyWith(isLoading: false, isSuccess: true);

      // Invalidate all providers that depend on payment or customer data.
      _ref.invalidate(paymentHistoryProvider(payment.customerId));
      _ref.invalidate(recentPaymentsProvider);
      _ref.invalidate(filteredCustomersProvider);
      _ref.invalidate(customerListProvider);
      _ref.invalidate(customersDueTodayProvider);
      _ref.invalidate(customerDetailProvider(payment.customerId));
      _ref.invalidate(dashboardStatsProvider);

      return paymentId;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to record payment: ${e.toString()}',
      );
      return null;
    }
  }

  /// Resets the state back to idle (no loading, no error, no success).
  void reset() {
    state = const PaymentRecordState();
  }
}

/// Provides the payment recording notifier.
///
/// Usage:
/// ```dart
/// final notifier = ref.read(paymentRecordProvider.notifier);
/// final id = await notifier.recordPayment(payment);
/// ```
final paymentRecordProvider =
    StateNotifierProvider<PaymentRecordNotifier, PaymentRecordState>((ref) {
  final repo = ref.watch(paymentRepositoryProvider);
  return PaymentRecordNotifier(ref, repo);
});
