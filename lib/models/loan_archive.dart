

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
      customerId: map['customerId'] as String? ?? '',
      loanAmount: (map['loanAmount'] as num?)?.toDouble() ?? 0.0,
      weeklyAmount: (map['weeklyAmount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0.0,
      balanceAmount: (map['balanceAmount'] as num?)?.toDouble() ?? 0.0,
      totalWeeks: (map['totalWeeks'] as num?)?.toInt() ?? 12,
      startDate: map['startDate'] != null ? DateTime.parse(map['startDate'] as String) : DateTime.now(),
      archivedAt: map['archivedAt'] != null ? DateTime.parse(map['archivedAt'] as String) : DateTime.now(),
      status: map['status'] as String? ?? 'CLOSED',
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
