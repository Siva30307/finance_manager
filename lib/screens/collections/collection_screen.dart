import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:finance/core/constants.dart';
import '../../models/customer.dart';
import '../../models/payment.dart';
import 'package:finance/providers/payment_provider.dart';
import 'package:finance/providers/route_provider.dart';
import '../../providers/customer_provider.dart';

class CollectionScreen extends ConsumerStatefulWidget {
  final String? preselectedCustomerId;

  const CollectionScreen({super.key, this.preselectedCustomerId});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _remarksController = TextEditingController();
  DateTime _paymentDate = DateTime.now();
  Customer? _selectedCustomer;
  bool _isLoading = false;
  bool _filterByTodayRoute = true;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedCustomerId != null) {
      _loadCustomer(widget.preselectedCustomerId!);
    }
  }

  Future<void> _loadCustomer(String id) async {
    final repo = ref.read(customerRepositoryProvider);
    final customer = await repo.getCustomerById(id);
    if (customer != null) {
      setState(() {
        _selectedCustomer = customer;
        _updateAmount();
      });
    }
  }

  void _updateAmount() {
    if (_selectedCustomer == null) {
      _amountController.text = '0';
    } else {
      _amountController.text = _selectedCustomer!.weeklyAmount.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _savePayment({bool isPending = false}) async {
    if (!isPending && !_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final payment = Payment(
        customerId: _selectedCustomer!.id!,
        weekNumbers: [],
        paymentDate: _paymentDate,
        amount: isPending ? 0.0 : double.parse(_amountController.text),
        paymentMode: isPending ? 'Pending' : 'Cash',
        remarks: _remarksController.text.isEmpty ? null : _remarksController.text,
        createdAt: DateTime.now(),
      );

      final repo = ref.read(paymentRepositoryProvider);
      await repo.recordPayment(payment);
      
      // Refresh providers
      ref.invalidate(filteredCustomersProvider);
      ref.invalidate(customerDetailProvider(_selectedCustomer!.id!));
      ref.invalidate(paymentHistoryProvider(_selectedCustomer!.id!));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment recorded successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(filteredCustomersProvider);
    final todayRouteAsync = ref.watch(todayRouteProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Payment'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.preselectedCustomerId == null)
                      customersAsync.when(
                        data: (customers) {
                          return DropdownButtonFormField<Customer>(
                            decoration: const InputDecoration(
                              labelText: 'Select Customer',
                              prefixIcon: Icon(Icons.person),
                            ),
                            initialValue: _selectedCustomer,
                            items: customers.where((c) {
                              if (c.status == AppConstants.statusCompleted) return false;
                              
                              if (_filterByTodayRoute) {
                                final plan = todayRouteAsync.value;
                                if (plan != null && plan.locations.isNotEmpty) {
                                  return c.location != null && plan.locations.contains(c.location);
                                }
                              }
                              return true;
                            }).map((c) {
                              return DropdownMenuItem(
                                value: c,
                                child: Text('${c.name} - ${c.phone}'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedCustomer = val;
                                _updateAmount();
                              });
                            },
                            validator: (val) => val == null ? 'Required' : null,
                          );
                        },
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (err, stack) => Text('Error loading customers: $err'),
                      ),
                    const SizedBox(height: 12),
                    if (widget.preselectedCustomerId == null)
                      SwitchListTile(
                        title: const Text("Show only today's route"),
                        subtitle: todayRouteAsync.when(
                          data: (plan) => Text(plan != null && plan.locations.isNotEmpty ? 'Locations: ${plan.locations.join(', ')}' : 'No route defined for today'),
                          loading: () => const Text('Loading...'),
                          error: (e, s) => const Text('Error loading route'),
                        ),
                        value: _filterByTodayRoute,
                        onChanged: (val) {
                          setState(() {
                            _filterByTodayRoute = val;
                            _selectedCustomer = null;
                            _amountController.text = '';
                          });
                        },
                      ),
                    const SizedBox(height: 12),
                    if (_selectedCustomer != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Customer Details',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(),
                              const SizedBox(height: 8),
                              _buildDetailRow('Name', _selectedCustomer!.name),
                              _buildDetailRow('Weekly Installment', '${AppConstants.currencySymbol}${_selectedCustomer!.weeklyAmount.toStringAsFixed(2)}'),
                              _buildDetailRow('Current Balance', '${AppConstants.currencySymbol}${_selectedCustomer!.balanceAmount.toStringAsFixed(2)}'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Past Week History',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 250,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Consumer(
                          builder: (context, ref, child) {
                            final historyAsync = ref.watch(paymentHistoryProvider(_selectedCustomer!.id!));
                            return historyAsync.when(
                              data: (payments) {
                                if (payments.isEmpty) {
                                  return const Center(child: Text('No payments yet', style: TextStyle(color: Colors.grey)));
                                }
                                return ListView.builder(
                                  itemCount: payments.length,
                                  itemBuilder: (context, index) {
                                    // Payments are already ordered by date descending usually, but we want chronological "Week X"
                                    // Let's just list them as "Payment {index}" or display date and amount.
                                    final payment = payments[payments.length - 1 - index]; // reverse to show oldest first as Week 1
                                    final weekNum = index + 1;
                                    final isPending = payment.amount == 0 && payment.paymentMode == 'Pending';
                                    
                                    return ListTile(
                                      title: Text(
                                        'Week $weekNum',
                                        style: TextStyle(
                                          color: isPending ? Colors.orange : Colors.green,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(DateFormat(AppConstants.dateFormat).format(payment.paymentDate)),
                                      trailing: Text(
                                        isPending ? 'Pending' : '${AppConstants.currencySymbol}${payment.amount.toStringAsFixed(0)} Paid',
                                        style: TextStyle(
                                          color: isPending ? Colors.orange : Colors.green,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                              loading: () => const Center(child: CircularProgressIndicator()),
                              error: (e, st) => Center(child: Text('Error: $e')),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          prefixIcon: Icon(Icons.currency_rupee),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (val) {
                          if (val == null || val.isEmpty) return 'Required';
                          final amount = double.tryParse(val);
                          if (amount == null || amount < 0) return 'Invalid amount';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Payment Date'),
                        subtitle: Text(DateFormat(AppConstants.dateFormat).format(_paymentDate)),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _paymentDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _paymentDate = date);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _remarksController,
                        decoration: const InputDecoration(
                          labelText: 'Remarks (Optional)',
                          prefixIcon: Icon(Icons.notes),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _savePayment(isPending: true),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                foregroundColor: Colors.orange.shade800,
                                side: BorderSide(color: Colors.orange.shade800),
                              ),
                              child: const Text('Mark as Pending', style: TextStyle(fontSize: 16)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _savePayment(isPending: false),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: const Text('Add Payment', style: TextStyle(fontSize: 16)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
