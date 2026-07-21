import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finance/models/payment.dart';
import 'package:finance/models/customer.dart';

class PaymentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> recordPayment(Payment payment) async {
    final paymentRef = _firestore.collection('payments').doc();
    final customerRef = _firestore.collection('customers').doc(payment.customerId);

    await _firestore.runTransaction((transaction) async {
      final customerDoc = await transaction.get(customerRef);
      if (!customerDoc.exists) {
        throw Exception('Customer with ID ${payment.customerId} not found.');
      }
      
      final customerMap = customerDoc.data()!;
      final customer = Customer.fromMap(customerMap, id: customerDoc.id);

      final newPaidAmount = customer.paidAmount + payment.amount;
      final newBalanceAmount = customer.loanAmount - newPaidAmount;
      final newStatus = newBalanceAmount <= 0.0 ? 'completed' : customer.status;

      List<int> updatedPaidWeeks = List.from(customer.paidWeeks);
      List<int> updatedPendingWeeks = List.from(customer.pendingWeeks);
      
      if (payment.paymentMode == 'Pending') {
        for (final w in payment.weekNumbers) {
          if (!updatedPendingWeeks.contains(w) && !updatedPaidWeeks.contains(w)) {
            updatedPendingWeeks.add(w);
          }
        }
      } else {
        for (final w in payment.weekNumbers) {
          if (!updatedPaidWeeks.contains(w)) {
            updatedPaidWeeks.add(w);
          }
          updatedPendingWeeks.remove(w);
        }
      }

      transaction.update(customerRef, {
        'paidAmount': newPaidAmount,
        'balanceAmount': newBalanceAmount < 0.0 ? 0.0 : newBalanceAmount,
        'status': newStatus,
        'paidWeeks': updatedPaidWeeks,
        'pendingWeeks': updatedPendingWeeks,
      });

      final paymentData = payment.toMap();
      paymentData.remove('id');
      paymentData.remove('customerName');
      transaction.set(paymentRef, paymentData);
    });

    return paymentRef.id;
  }

  Future<List<Payment>> getPaymentHistory(String customerId) async {
    final snapshot = await _firestore.collection('payments')
        .where('customerId', isEqualTo: customerId)
        .get();
    
    final payments = snapshot.docs.map((doc) => Payment.fromMap(doc.data(), id: doc.id)).toList();
    
    // Sort locally by max weekNumber descending
    payments.sort((a, b) {
      final maxA = a.weekNumbers.isEmpty ? 0 : a.weekNumbers.reduce((max, e) => e > max ? e : max);
      final maxB = b.weekNumbers.isEmpty ? 0 : b.weekNumbers.reduce((max, e) => e > max ? e : max);
      return maxB.compareTo(maxA);
    });
    return payments;
  }

  Future<List<Payment>> getRecentPayments() async {
    final snapshot = await _firestore.collection('payments')
        .orderBy('paymentDate', descending: true)
        .limit(10)
        .get();
    return await _populateCustomerNames(snapshot.docs);
  }

  Future<List<Payment>> _populateCustomerNames(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final payments = <Payment>[];
    for (var doc in docs) {
      final payment = Payment.fromMap(doc.data(), id: doc.id);
      final customerDoc = await _firestore.collection('customers').doc(payment.customerId).get();
      if (customerDoc.exists) {
        payments.add(payment.copyWith(customerName: customerDoc.data()?['name']));
      } else {
        payments.add(payment);
      }
    }
    return payments;
  }

  Future<double> getTodayCollection() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return _getCollectionBetween(start, end);
  }

  Future<double> getWeekCollection() async {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(start.year, start.month, start.day);
    final end = startOfWeek.add(const Duration(days: 7));
    return _getCollectionBetween(startOfWeek, end);
  }

  Future<double> getMonthCollection() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    return _getCollectionBetween(start, end);
  }

  Future<double> _getCollectionBetween(DateTime start, DateTime end) async {
    final snapshot = await _firestore.collection('payments')
        .where('paymentDate', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('paymentDate', isLessThan: end.toIso8601String())
        .get();
    double total = 0.0;
    for (var doc in snapshot.docs) {
      total += (doc.data()['amount'] as num).toDouble();
    }
    return total;
  }

  Future<List<Payment>> getPaymentsByDateRange(DateTime start, DateTime end) async {
    // End is inclusive in the old system, so we add 1 day and use isLessThan if we just compare to end of day.
    final endPlusOne = end.add(const Duration(days: 1));
    final snapshot = await _firestore.collection('payments')
        .where('paymentDate', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('paymentDate', isLessThan: endPlusOne.toIso8601String())
        .orderBy('paymentDate', descending: true)
        .get();
    return await _populateCustomerNames(snapshot.docs);
  }
}
