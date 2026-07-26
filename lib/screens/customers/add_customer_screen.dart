import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:finance/models/customer.dart';
import 'package:finance/repository/customer_repository.dart';
import 'package:finance/core/constants.dart';
import 'package:finance/widgets/custom_text_field.dart';
import 'package:finance/widgets/loading_overlay.dart';
import 'package:finance/providers/route_provider.dart';

/// Add/Edit customer form screen.
///
/// When [customer] is provided (via route arguments), the screen
/// operates in edit mode, pre-filling all fields. Otherwise,
/// it creates a new customer.
class AddCustomerScreen extends ConsumerStatefulWidget {
  final Customer? customer;
  const AddCustomerScreen({super.key, this.customer});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _principalAmountController = TextEditingController();
  final _interestAmountController = TextEditingController();
  final _loanAmountController = TextEditingController(); // Total Payable
  final _weeklyAmountController = TextEditingController();
  final _totalWeeksController = TextEditingController(text: '12');
  final _notesController = TextEditingController();

  DateTime? _startDate = DateTime.now();
  String? _profilePhotoPath;
  bool _isLoading = false;
  bool _isEditMode = false;
  Customer? _existingCustomer;
  String? _selectedLocation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check if editing an existing customer
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Customer && !_isEditMode) {
      _isEditMode = true;
      _existingCustomer = args;
      _populateFields(args);
    }
  }

  void _populateFields(Customer customer) {
    _nameController.text = customer.name;
    _phoneController.text = customer.phone;
    _addressController.text = customer.address;
    _selectedLocation = customer.location;
    _principalAmountController.text = customer.principalAmount.toString();
    _interestAmountController.text = customer.interestAmount.toString();
    _loanAmountController.text = customer.loanAmount.toString();
    _weeklyAmountController.text = customer.weeklyAmount.toString();
    _totalWeeksController.text = customer.totalWeeks.toString();
    _startDate = customer.startDate;
    _profilePhotoPath = customer.profilePhoto;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _principalAmountController.dispose();
    _interestAmountController.dispose();
    _loanAmountController.dispose();
    _weeklyAmountController.dispose();
    _totalWeeksController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() {
        _profilePhotoPath = picked.path;
      });
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a start date'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = CustomerRepository();
      final customer = Customer(
        id: _existingCustomer?.id,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        location: _selectedLocation,
        principalAmount: double.parse(_principalAmountController.text.trim()),
        interestAmount: double.parse(_interestAmountController.text.trim()),
        loanAmount: double.parse(_loanAmountController.text.trim()),
        weeklyAmount: double.parse(_weeklyAmountController.text.trim()),
        startDate: _startDate!,
        totalWeeks: int.parse(_totalWeeksController.text.trim()),
        paidAmount: _existingCustomer?.paidAmount ?? 0,
        balanceAmount: _existingCustomer?.balanceAmount ??
            double.parse(_loanAmountController.text.trim()),
        status: _existingCustomer?.status ?? AppConstants.statusActive,
        profilePhoto: _profilePhotoPath,
        createdAt: _existingCustomer?.createdAt ?? DateTime.now(),
      );

      if (_isEditMode) {
        await repo.updateCustomer(customer);
      } else {
        await repo.addCustomer(customer);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Customer updated successfully'
                : 'Customer added successfully',
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final routesAsync = ref.watch(allRoutesProvider);
    final dateFormat = DateFormat(AppConstants.dateFormat);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Customer' : 'Add Customer',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _isLoading ? null : _handleSave,
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        message: 'Saving customer...',
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile photo section
                Center(
                  child: GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor:
                              theme.colorScheme.primaryContainer,
                          backgroundImage: _profilePhotoPath != null
                              ? NetworkImage(_profilePhotoPath!)
                              : null,
                          child: _profilePhotoPath == null
                              ? Icon(
                                  Icons.person,
                                  size: 48,
                                  color:
                                      theme.colorScheme.onPrimaryContainer,
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              size: 16,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Personal Information section
                _buildSectionTitle(context, 'Personal Information'),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name *',
                  hint: 'Enter customer name',
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone Number *',
                  hint: 'Enter phone number',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Phone number is required';
                    }
                    if (value.trim().length < 10) {
                      return 'Enter a valid phone number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                routesAsync.when(
                  data: (routes) {
                    final Set<String> uniqueLocations = {};
                    for (var route in routes) {
                      uniqueLocations.addAll(route.locations);
                    }
                    final sortedLocations = uniqueLocations.toList()..sort();
                    
                    return DropdownButtonFormField<String?>(
                      decoration: InputDecoration(
                        labelText: 'Routing Location',
                        hintText: 'Select village or area for routing (Optional)',
                        prefixIcon: const Icon(Icons.map_outlined),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      isExpanded: true,
                      initialValue: _selectedLocation,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('None (No Route)'),
                        ),
                        ...sortedLocations.map((loc) {
                          return DropdownMenuItem(
                            value: loc,
                            child: Text(loc),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _selectedLocation = val;
                        });
                      },
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (err, stack) => const Text('Error loading locations'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _addressController,
                  label: 'Address',
                  hint: 'Enter customer address',
                  prefixIcon: Icons.location_on_outlined,
                  maxLines: 2,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 24),

                // Loan Details section
                _buildSectionTitle(context, 'Loan Details'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _principalAmountController,
                        label: 'Principal *',
                        hint: '10000',
                        prefixIcon: Icons.account_balance_wallet,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (val) {
                          final principal = double.tryParse(val) ?? 0.0;
                          final interest = principal * 0.20;
                          final total = principal + interest;
                          final weeks = int.tryParse(_totalWeeksController.text) ?? 12;
                          _interestAmountController.text = interest.toStringAsFixed(0);
                          _loanAmountController.text = total.toStringAsFixed(0);
                          _weeklyAmountController.text = (total / weeks).toStringAsFixed(0);
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return 'Required';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        controller: _interestAmountController,
                        label: 'Interest *',
                        hint: '2000',
                        prefixIcon: Icons.percent,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (val) {
                          final principal = double.tryParse(_principalAmountController.text) ?? 0.0;
                          final interest = double.tryParse(val) ?? 0.0;
                          final total = principal + interest;
                          final weeks = int.tryParse(_totalWeeksController.text) ?? 12;
                          _loanAmountController.text = total.toStringAsFixed(0);
                          _weeklyAmountController.text = (total / weeks).toStringAsFixed(0);
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return 'Required';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _loanAmountController,
                        label: 'Total Payable *',
                        hint: '12000',
                        readOnly: true,
                        prefixIcon: Icons.currency_rupee,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          final amount = double.tryParse(value.trim());
                          if (amount == null || amount <= 0) {
                            return 'Invalid amount';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        controller: _weeklyAmountController,
                        label: 'Weekly Amount *',
                        hint: '0.00',
                        prefixIcon: Icons.payments_outlined,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          final amount = double.tryParse(value.trim());
                          if (amount == null || amount <= 0) {
                            return 'Invalid amount';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        label: 'Start Date *',
                        hint: 'Select date',
                        prefixIcon: Icons.calendar_today_outlined,
                        readOnly: true,
                        onTap: _pickDate,
                        controller: TextEditingController(
                          text: _startDate != null
                              ? dateFormat.format(_startDate!)
                              : '',
                        ),
                        validator: (value) {
                          if (_startDate == null) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        controller: _totalWeeksController,
                        label: 'Total Weeks *',
                        hint: 'e.g. 52',
                        prefixIcon: Icons.date_range_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          final weeks = int.tryParse(value.trim());
                          if (weeks == null || weeks <= 0) {
                            return 'Invalid';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _notesController,
                  label: 'Notes',
                  hint: 'Additional notes (optional)',
                  prefixIcon: Icons.notes_outlined,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 32),

                // Full-width save button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _isLoading ? null : _handleSave,
                    icon: Icon(
                      _isEditMode ? Icons.update : Icons.person_add,
                      size: 20,
                    ),
                    label: Text(
                      _isEditMode ? 'Update Customer' : 'Add Customer',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
