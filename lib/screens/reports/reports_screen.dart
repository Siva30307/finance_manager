import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../../core/constants.dart';
import '../../services/export_service.dart';
import '../../providers/payment_provider.dart';
import '../../repository/customer_repository.dart';
import '../../repository/payment_repository.dart';
import '../../models/customer.dart';
import '../../models/payment.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _selectedReportType = 'Daily Collection';
  final List<String> _reportTypes = [
    'Daily Collection',
    'Weekly Collection',
    'Monthly Collection',
    'Customer Ledger',
    'Outstanding Report'
  ];

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  Customer? _selectedCustomer;
  List<Customer> _allCustomers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    final customers = await CustomerRepository().getCustomers();
    if (mounted) {
      setState(() {
        _allCustomers = customers;
      });
    }
  }

  Future<void> _exportReport() async {
    setState(() => _isLoading = true);
    try {
      if (_selectedReportType == 'Daily Collection' || _selectedReportType == 'Weekly Collection' || _selectedReportType == 'Monthly Collection') {
        final repo = ref.read(paymentRepositoryProvider);
        final payments = await repo.getPaymentsByDateRange(
          DateTime(_startDate.year, _startDate.month, _startDate.day),
          DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59),
        );
        final pdf = await ExportService.generateDailyReport(payments, _startDate);
        await Printing.sharePdf(bytes: await pdf.save(), filename: 'report_${_startDate.millisecondsSinceEpoch}.pdf');
      } else if (_selectedReportType == 'Customer Ledger') {
        if (_selectedCustomer == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a customer')));
          return;
        }
        final repo = ref.read(paymentRepositoryProvider);
        final payments = await repo.getPaymentHistory(_selectedCustomer!.id!);
        final pdf = await ExportService.generateCustomerLedger(_selectedCustomer!, payments);
        await Printing.sharePdf(bytes: await pdf.save(), filename: 'ledger_${_selectedCustomer!.id}.pdf');
      } else if (_selectedReportType == 'Outstanding Report') {
        final customers = await CustomerRepository().getCustomers();
        final pdf = await ExportService.generateOutstandingReport(customers);
        await Printing.sharePdf(bytes: await pdf.save(), filename: 'outstanding.pdf');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Select Report Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedReportType,
                            decoration: const InputDecoration(border: OutlineInputBorder()),
                            items: _reportTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedReportType = val);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_selectedReportType != 'Customer Ledger' && _selectedReportType != 'Outstanding Report')
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Date Range', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: ListTile(
                                    title: const Text('From', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    subtitle: Text(DateFormat(AppConstants.dateFormat).format(_startDate)),
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate: _startDate,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime(2100),
                                      );
                                      if (date != null) setState(() => _startDate = date);
                                    },
                                  ),
                                ),
                                Expanded(
                                  child: ListTile(
                                    title: const Text('To', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    subtitle: Text(DateFormat(AppConstants.dateFormat).format(_endDate)),
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate: _endDate,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime(2100),
                                      );
                                      if (date != null) setState(() => _endDate = date);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_selectedReportType == 'Customer Ledger')
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Select Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<Customer>(
                              initialValue: _selectedCustomer,
                              decoration: const InputDecoration(border: OutlineInputBorder()),
                              items: _allCustomers.map((c) => DropdownMenuItem(value: c, child: Text('${c.name} - ${c.phone}'))).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedCustomer = val);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: _exportReport,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Export & Share PDF'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
