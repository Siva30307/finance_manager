import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a historical (closed or adjusted) loan record for a customer.
class LoanArchive {
  final String? id;
  final String customerId;
  final double loanAmount;
  final double weeklyAmount;
  final double paidAmount;
  final double balanceAmount;
  final int totalWeeks;
  final DateTime startDate;
  final DateTime archivedAt;
  final String status; // 'CLOSED' or 'ADJUSTED'
  
  const LoanArchive({
    this.id,
    required this.customerId,
    required this.loanAmount,
    required this.weeklyAmount,
    required this.paidAmount,
    required this.balanceAmount,
    required this.totalWeeks,
    required this.startDate,
    required this.archivedAt,
    required this.status,
  });

  factory LoanArchive.fromMap(Map<String, dynamic> map, {String? id}) {
    return LoanArchive(
      id: id ?? map['id'] as String?,
      customerId: map['customerId'] as String,
      loanAmount: (map['loanAmount'] as num).toDouble(),
      weeklyAmount: (map['weeklyAmount'] as num).toDouble(),
      paidAmount: (map['paidAmount'] as num).toDouble(),
      balanceAmount: (map['balanceAmount'] as num).toDouble(),
      totalWeeks: map['totalWeeks'] as int,
      startDate: DateTime.parse(map['startDate'] as String),
      archivedAt: DateTime.parse(map['archivedAt'] as String),
      status: map['status'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customerId': customerId,
      'loanAmount': loanAmount,
      'weeklyAmount': weeklyAmount,
      'paidAmount': paidAmount,
      'balanceAmount': balanceAmount,
      'totalWeeks': totalWeeks,
      'startDate': startDate.toIso8601String(),
      'archivedAt': archivedAt.toIso8601String(),
      'status': status,
    };
  }
}
