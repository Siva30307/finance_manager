import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:finance/models/customer.dart';
import 'package:finance/models/payment.dart';
import 'package:finance/providers/customer_provider.dart';
import 'package:finance/providers/payment_provider.dart';
import 'package:finance/repository/customer_repository.dart';
import 'package:finance/core/routes.dart';
import 'package:finance/core/constants.dart';
import 'package:finance/widgets/empty_state.dart';

/// Customer detail screen showing comprehensive customer information,
/// QR code, loan progress, and complete payment history.
///
/// Receives a [customerId] via route arguments and loads the customer
/// and their payment history using Riverpod providers.
class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerDetailProvider(customerId));
    final paymentsAsync = ref.watch(paymentHistoryProvider(customerId));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currencyFormat = NumberFormat('#,##,###.##', 'en_IN');
    final dateFormat = DateFormat(AppConstants.dateFormat);

    return customerAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 12),
              Text('Failed to load customer',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(error.toString(), style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: () =>
                    ref.invalidate(customerDetailProvider(customerId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (customer) {
        if (customer == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              title: 'Customer Not Found',
              subtitle: 'This customer may have been deleted.',
              icon: Icons.person_off,
            ),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Simple pinned SliverAppBar
              SliverAppBar(
                pinned: true,
                title: Text(
                  customer.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Edit Customer',
                    onPressed: () async {
                      final result = await Navigator.of(context).pushNamed(
                        AppRoutes.editCustomer,
                        arguments: customer,
                      );
                      if (result == true) {
                        ref.invalidate(customerDetailProvider(customerId));
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: 'Delete Customer',
                    onPressed: () =>
                        _showDeleteConfirmation(context, ref, customer),
                  ),
                ],
              ),

              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Customer info card
                    _buildInfoCard(
                        context, customer, currencyFormat, dateFormat),
                    const SizedBox(height: 16),

                    // Progress section
                    _buildProgressSection(
                        context, customer, currencyFormat),
                    const SizedBox(height: 16),

                    // Actions
                    _buildActionButtons(context, customer, ref),
                    const SizedBox(height: 16),

                    // Payment history header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Icon(Icons.history,
                              size: 20, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Payment History',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),

              // Payment history table
              paymentsAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
                error: (error, stack) => SliverToBoxAdapter(
                  child: Center(
                    child: Text('Failed to load payments: $error'),
                  ),
                ),
                data: (payments) {
                  if (payments.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: EmptyState(
                          title: 'No Payments Yet',
                          subtitle:
                              'Record the first payment for this customer.',
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                    );
                  }

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              colorScheme.surfaceContainerHighest,
                            ),
                            columns: const [
                              DataColumn(
                                  label: Text('Week',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              DataColumn(
                                  label: Text('Date',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              DataColumn(
                                  label: Text('Amount',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  numeric: true),
                              DataColumn(
                                  label: Text('Mode',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              DataColumn(
                                  label: Text('Remarks',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                            ],
                            rows: payments.map((payment) {
                              return DataRow(cells: [
                                DataCell(Text(payment.weekNumbers.join(', '))),
                                DataCell(Text(dateFormat
                                    .format(payment.paymentDate))),
                                DataCell(Text(
                                  '${AppConstants.currencySymbol}${currencyFormat.format(payment.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green.shade700,
                                  ),
                                )),
                                DataCell(_buildPaymentModeChip(
                                    payment.paymentMode)),
                                DataCell(Text(
                                  payment.remarks ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )),
                              ]);
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              final result = await Navigator.of(context).pushNamed(
                AppRoutes.addCollection,
                arguments: customerId,
              );
              if (result == true) {
                ref.invalidate(customerDetailProvider(customerId));
                ref.invalidate(paymentHistoryProvider(customerId));
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Payment'),
          ),
        );
      },
    );
  }

  /// Builds the customer information card with key details in a grid.
  Widget _buildInfoCard(
    BuildContext context,
    Customer customer,
    NumberFormat currencyFormat,
    DateFormat dateFormat,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Contact row
              Row(
                children: [
                  Icon(Icons.phone,
                      size: 16, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(customer.phone,
                      style: theme.textTheme.bodyMedium),
                  const Spacer(),
                  if (customer.address.isNotEmpty) ...[
                    Icon(Icons.location_on,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        customer.address,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
              const Divider(height: 24),
              // Stats grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.5,
                children: [
                  _buildDetailItem(
                    context,
                    'Loan Amount',
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.loanAmount)}',
                    Icons.account_balance,
                  ),
                  _buildDetailItem(
                    context,
                    'Weekly Amount',
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.weeklyAmount)}',
                    Icons.payments,
                  ),
                  _buildDetailItem(
                    context,
                    'Paid Amount',
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.paidAmount)}',
                    Icons.check_circle,
                  ),
                  _buildDetailItem(
                    context,
                    'Balance',
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.balanceAmount)}',
                    Icons.pending,
                  ),
                  _buildDetailItem(
                    context,
                    'Start Date',
                    dateFormat.format(customer.startDate),
                    Icons.calendar_today,
                  ),
                  _buildDetailItem(
                    context,
                    'Total Weeks',
                    '${customer.totalWeeks}',
                    Icons.date_range,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A single detail item in the info card grid.
  Widget _buildDetailItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Builds the loan progress section with a visual progress bar.
  Widget _buildProgressSection(
    BuildContext context,
    Customer customer,
    NumberFormat currencyFormat,
  ) {
    final theme = Theme.of(context);
    final progress = customer.progressPercent.clamp(0.0, 1.0);
    final progressColor = progress >= 1.0
        ? Colors.blue.shade600
        : progress >= 0.5
            ? Colors.green.shade600
            : Colors.orange.shade600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Repayment Progress',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toStringAsFixed(1)}%',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: progressColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor:
                      theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Paid: ${AppConstants.currencySymbol}${currencyFormat.format(customer.paidAmount)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Remaining: ${AppConstants.currencySymbol}${currencyFormat.format(customer.balanceAmount)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.orange.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }



  /// Builds a small chip for payment mode display in the DataTable.
  Widget _buildPaymentModeChip(String mode) {
    Color color;
    switch (mode.toLowerCase()) {
      case 'cash':
        color = Colors.green;
        break;
      case 'upi':
        color = Colors.deepPurple;
        break;
      case 'bank transfer':
        color = Colors.blue;
        break;
      case 'cheque':
        color = Colors.orange;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        mode,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  /// Shows a confirmation dialog before deleting the customer.
  void _showDeleteConfirmation(
    BuildContext context,
    WidgetRef ref,
    Customer customer,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(context).colorScheme.error,
          size: 40,
        ),
        title: const Text('Delete Customer?'),
        content: Text(
          'Are you sure you want to delete "${customer.name}"? '
          'This action cannot be undone and all payment history will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await CustomerRepository().deleteCustomer(customer.id!);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Customer deleted successfully'),
                      backgroundColor: Colors.green.shade600,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                  Navigator.of(context).pop(true);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red.shade600,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
  Widget _buildActionButtons(BuildContext context, Customer customer, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showExtendDialog(context, ref, customer),
              icon: const Icon(Icons.more_time),
              label: const Text('Extend Grace'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => _showRenewDialog(context, ref, customer),
              icon: const Icon(Icons.autorenew),
              label: const Text('Renew Loan'),
            ),
          ),
        ],
      ),
    );
  }

  void _showExtendDialog(BuildContext context, WidgetRef ref, Customer customer) {
    final daysController = TextEditingController();
    final reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Extend Loan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: daysController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Grace Period (Days)',
                hintText: 'e.g., 14 for 2 weeks',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for extension',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final days = int.tryParse(daysController.text);
              if (days == null || days <= 0) return;
              
              Navigator.of(dialogContext).pop();
              try {
                await CustomerRepository().extendLoan(customer.id!, days, reasonController.text);
                if (context.mounted) ref.invalidate(customerDetailProvider(customer.id!));
              } catch (e) {
                // handle error
              }
            },
            child: const Text('Extend'),
          ),
        ],
      ),
    );
  }

  void _showRenewDialog(BuildContext context, WidgetRef ref, Customer customer) {
    final principalController = TextEditingController(text: '10000');
    double principal = 10000;
    double interest = 2000;
    double totalPayable = 12000;
    double disbursement = principal - customer.balanceAmount;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          void updateCalculations(String value) {
            final p = double.tryParse(value) ?? 0.0;
            setState(() {
              principal = p;
              interest = p * 0.20; // 20% interest pucca
              totalPayable = principal + interest;
              disbursement = principal - customer.balanceAmount;
            });
          }

          return AlertDialog(
            title: const Text('Renew Loan'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Previous Pending Dues: ₹${customer.balanceAmount.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: principalController,
                    keyboardType: TextInputType.number,
                    onChanged: updateCalculations,
                    decoration: const InputDecoration(
                      labelText: 'New Principal Amount',
                      prefixText: '₹ ',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Interest (20% fixed): ₹${interest.toStringAsFixed(0)}'),
                  const SizedBox(height: 8),
                  Text('Total Payable (12 Weeks): ₹${totalPayable.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Amount to give customer:',
                            style: TextStyle(fontSize: 12, color: Colors.green)),
                        const SizedBox(height: 4),
                        Text('₹${disbursement.toStringAsFixed(0)}',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: disbursement >= 0 ? Colors.green.shade800 : Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: disbursement < 0 ? null : () async {
                  if (totalPayable <= 0) return;
                  
                  Navigator.of(dialogContext).pop();
                  try {
                    await CustomerRepository().renewLoan(customer.id!, totalPayable, customer.balanceAmount);
                    if (context.mounted) {
                      ref.invalidate(customerDetailProvider(customer.id!));
                      ref.invalidate(paymentHistoryProvider(customer.id!));
                    }
                  } catch (e) {
                    // handle error
                  }
                },
                child: const Text('Confirm Renewal'),
              ),
            ],
          );
        },
      ),
    );
  }
}
