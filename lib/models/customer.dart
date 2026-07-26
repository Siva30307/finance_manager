import 'dart:convert';

/// Represents a customer (borrower) in the weekly collection system.
///
/// Each customer has a loan with a fixed [loanAmount] broken into
/// equal [weeklyAmount] payments over [totalWeeks]. The model tracks
/// paid and outstanding balances and provides convenience getters for
/// progress, overdue status, and next-due date.
class Customer {
  /// Unique database identifier; `null` before the first insert.
  final String? id;

  /// Full name of the customer.
  final String name;

  /// Phone / mobile number.
  final String phone;

  /// Residential or business address.
  final String address;

  /// Total loan principal disbursed to the customer (e.g., 10000).
  final double principalAmount;

  /// Interest amount charged on the principal (e.g., 2000).
  final double interestAmount;

  /// Total loan amount (Principal + Interest) to be collected (e.g., 12000).
  final double loanAmount;

  /// Fixed amount to be collected every week.
  final double weeklyAmount;

  /// The date on which the first weekly payment was/is due.
  final DateTime startDate;

  /// Total number of weekly installments for this loan.
  final int totalWeeks;

  /// Cumulative amount collected so far.
  final double paidAmount;

  /// Outstanding balance remaining to be collected.
  final double balanceAmount;

  /// Current lifecycle status: `Active`, `Completed`, or `Defaulted`.
  final String status;

  /// Optional profile photo stored as a base-64 string or file path.
  final String? profilePhoto;

  /// Timestamp when the customer record was created.
  final DateTime createdAt;

  /// List of week numbers (1-indexed) that have been paid.
  final List<int> paidWeeks;

  /// List of week numbers (1-indexed) that are explicitly marked pending.
  final List<int> pendingWeeks;

  /// Number of days the loan has been extended (grace period).
  final int extensionDays;

  /// Reason for the extension (e.g., "Medical").
  final String? extensionReason;

  /// Amount adjusted from a previous loan when renewed.
  final double? adjustedAmount;

  /// Creates a new [Customer] instance.
  const Customer({
    this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.principalAmount,
    required this.interestAmount,
    required this.loanAmount,
    required this.weeklyAmount,
    required this.startDate,
    required this.totalWeeks,
    this.paidAmount = 0.0,
    this.balanceAmount = 0.0,
    this.status = 'Active',
    this.profilePhoto,
    required this.createdAt,
    this.paidWeeks = const [],
    this.pendingWeeks = const [],
    this.extensionDays = 0,
    this.extensionReason,
    this.adjustedAmount,
  });

  // ---------------------------------------------------------------------------
  // Computed getters
  // ---------------------------------------------------------------------------

  /// Number of full weeks already paid.
  int get completedWeeks => paidWeeks.length;

  /// The next payment due date based on the earliest unpaid week.
  DateTime get nextDueDate {
    int firstUnpaid = 1;
    while (paidWeeks.contains(firstUnpaid) && firstUnpaid <= totalWeeks) {
      firstUnpaid++;
    }
    return startDate.add(Duration(days: 7 * (firstUnpaid - 1) + extensionDays));
  }

  /// Whether the customer's next payment is overdue.
  bool get isOverdue =>
      status == 'Active' && DateTime.now().isAfter(nextDueDate);

  /// Number of calendar days past the due date (0 if not overdue).
  int get daysOverdue =>
      isOverdue ? DateTime.now().difference(nextDueDate).inDays : 0;

  /// Fraction of loan repaid, clamped between 0 and 1.
  double get progressPercent =>
      loanAmount > 0 ? (paidAmount / loanAmount).clamp(0.0, 1.0) : 0.0;

  // ---------------------------------------------------------------------------
  // Serialization
  // ---------------------------------------------------------------------------

  /// Constructs a [Customer] from a SQLite row map.
  factory Customer.fromMap(Map<String, dynamic> map, {String? id}) {
    return Customer(
      id: id ?? map['id'] as String?,
      name: map['name'] as String? ?? 'Unknown',
      phone: map['phone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      principalAmount: (map['principalAmount'] as num?)?.toDouble() ?? (map['loanAmount'] as num?)?.toDouble() ?? 0.0,
      interestAmount: (map['interestAmount'] as num?)?.toDouble() ?? 0.0,
      loanAmount: (map['loanAmount'] as num?)?.toDouble() ?? 0.0,
      weeklyAmount: (map['weeklyAmount'] as num?)?.toDouble() ?? 0.0,
      startDate: map['startDate'] != null ? DateTime.parse(map['startDate'] as String) : DateTime.now(),
      totalWeeks: (map['totalWeeks'] as num?)?.toInt() ?? 12,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0.0,
      balanceAmount: (map['balanceAmount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] as String? ?? 'Active',
      profilePhoto: map['profilePhoto'] as String?,
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt'] as String) : DateTime.now(),
      paidWeeks: _parseWeekList(map['paidWeeks']),
      pendingWeeks: _parseWeekList(map['pendingWeeks']),
      extensionDays: (map['extensionDays'] as num?)?.toInt() ?? 0,
      extensionReason: map['extensionReason'] as String?,
      adjustedAmount: (map['adjustedAmount'] as num?)?.toDouble(),
    );
  }

  static List<int> _parseWeekList(dynamic value) {
    if (value == null) return [];
    if (value is String) {
      if (value.isEmpty) return [];
      try {
        final decoded = jsonDecode(value) as List;
        return decoded.map((e) => e as int).toList();
      } catch (_) {
        return [];
      }
    }
    if (value is List) {
      return value.whereType<int>().toList();
    }
    return [];
  }

  /// Converts this instance to a map suitable for SQLite insertion/update.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'principalAmount': principalAmount,
      'interestAmount': interestAmount,
      'loanAmount': loanAmount,
      'weeklyAmount': weeklyAmount,
      'startDate': startDate.toIso8601String(),
      'totalWeeks': totalWeeks,
      'paidAmount': paidAmount,
      'balanceAmount': balanceAmount,
      'status': status,
      'profilePhoto': profilePhoto,
      'createdAt': createdAt.toIso8601String(),
      'paidWeeks': jsonEncode(paidWeeks),
      'pendingWeeks': jsonEncode(pendingWeeks),
      'extensionDays': extensionDays,
      'extensionReason': extensionReason,
      'adjustedAmount': adjustedAmount,
    };
  }

  /// Returns a copy of this [Customer] with the given fields replaced.
  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? address,
    double? principalAmount,
    double? interestAmount,
    double? loanAmount,
    double? weeklyAmount,
    DateTime? startDate,
    int? totalWeeks,
    double? paidAmount,
    double? balanceAmount,
    String? status,
    String? profilePhoto,
    DateTime? createdAt,
    List<int>? paidWeeks,
    List<int>? pendingWeeks,
    int? extensionDays,
    String? extensionReason,
    double? adjustedAmount,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      principalAmount: principalAmount ?? this.principalAmount,
      interestAmount: interestAmount ?? this.interestAmount,
      loanAmount: loanAmount ?? this.loanAmount,
      weeklyAmount: weeklyAmount ?? this.weeklyAmount,
      startDate: startDate ?? this.startDate,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      paidAmount: paidAmount ?? this.paidAmount,
      balanceAmount: balanceAmount ?? this.balanceAmount,
      status: status ?? this.status,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      createdAt: createdAt ?? this.createdAt,
      paidWeeks: paidWeeks ?? this.paidWeeks,
      pendingWeeks: pendingWeeks ?? this.pendingWeeks,
      extensionDays: extensionDays ?? this.extensionDays,
      extensionReason: extensionReason ?? this.extensionReason,
      adjustedAmount: adjustedAmount ?? this.adjustedAmount,
    );
  }

  @override
  String toString() => 'Customer(id: $id, name: $name, status: $status)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Customer && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
