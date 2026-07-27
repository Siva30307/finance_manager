import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finance/models/customer.dart';
import 'package:finance/models/loan_archive.dart';

class CustomerRepository {
  final CollectionReference _collection = FirebaseFirestore.instance.collection('customers');

  Future<List<Customer>> getCustomers({String? search, String? statusFilter, String? locationFilter}) async {
    Query query = _collection;
    // We will do status filtering client-side to handle any case inconsistencies
    if (locationFilter != null && locationFilter.isNotEmpty && locationFilter.toLowerCase() != 'all') {
      query = query.where('location', isEqualTo: locationFilter);
    }
    
    final snapshot = await query.get();
    var customers = snapshot.docs.map((doc) => Customer.fromMap(doc.data() as Map<String, dynamic>, id: doc.id)).toList();
    
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter.toLowerCase() != 'all') {
      final s = statusFilter.toLowerCase();
      customers = customers.where((c) => c.status.toLowerCase() == s).toList();
    }
    
    if (search != null && search.trim().isNotEmpty) {
      final s = search.trim().toLowerCase();
      customers = customers.where((c) => c.name.toLowerCase().contains(s) || c.phone.contains(s)).toList();
    }
    
    // Sort by createdAt descending
    customers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return customers;
  }

  Future<Customer?> getCustomerById(String id) async {
    final doc = await _collection.doc(id).get();
    if (doc.exists) {
      return Customer.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
    }
    return null;
  }

  Future<String> addCustomer(Customer customer) async {
    final customerWithBalance = customer.copyWith(
      balanceAmount: customer.loanAmount,
      paidAmount: 0.0,
      status: 'active',
    );
    // Remove id from toMap if it exists by not setting it
    final docRef = await _collection.add(customerWithBalance.toMap());
    return docRef.id;
  }

  Future<void> updateCustomer(Customer customer) async {
    if (customer.id != null) {
      await _collection.doc(customer.id).update(customer.toMap());
    }
  }


  Future<void> renewLoan(String customerId, double principal, double interest, double newTotalPayable, double oldBalance) async {
    final customer = await getCustomerById(customerId);
    if (customer == null) throw Exception('Customer not found');
    
    // 1. Archive the current loan
    final archive = LoanArchive(
      customerId: customer.id!,
      loanAmount: customer.loanAmount,
      weeklyAmount: customer.weeklyAmount,
      paidAmount: customer.paidAmount,
      balanceAmount: customer.balanceAmount,
      totalWeeks: customer.totalWeeks,
      startDate: customer.startDate,
      archivedAt: DateTime.now(),
      status: 'ADJUSTED',
    );
    await FirebaseFirestore.instance.collection('loan_history').add(archive.toMap());
    
    // 2. Overwrite customer with new loan data
    final weeklyAmount = newTotalPayable / 12; // Assuming default 12 weeks
    final updatedCustomer = customer.copyWith(
      principalAmount: principal,
      interestAmount: interest,
      loanAmount: newTotalPayable,
      weeklyAmount: weeklyAmount,
      totalWeeks: 12, // Default 12 weeks for new loan
      paidAmount: 0,
      balanceAmount: newTotalPayable,
      startDate: DateTime.now(),
      status: 'ACTIVE',
      adjustedAmount: oldBalance,
      paidWeeks: [],
      pendingWeeks: [],
    );
    
    await updateCustomer(updatedCustomer);
  }


  Future<void> deleteCustomer(String id) async {
    await _collection.doc(id).delete();
  }

  Future<List<Customer>> getCustomersDueToday() async {
    final snapshot = await _collection.where('status', isEqualTo: 'active').get();
    final customers = snapshot.docs.map((doc) => Customer.fromMap(doc.data() as Map<String, dynamic>, id: doc.id)).toList();
    
    return customers.where((c) {
      final today = DateTime.now();
      final dueDate = c.nextDueDate;
      // Overdue or due today
      return c.isOverdue || (dueDate.year == today.year && dueDate.month == today.month && dueDate.day == today.day);
    }).toList();
  }
}
