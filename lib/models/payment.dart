import 'dart:convert';
///
/// Each payment is linked to a [customerId] and records the [weekNumber],
/// [amount], [paymentMode], and optional [remarks]. The [customerName]
/// field is populated only when the payment is fetched via a JOIN query
/// and is not persisted to the database.
class Payment {
  /// Unique database identifier; `null` before the first insert.
  final String? id;

  /// Foreign-key reference to the customer who made this payment.
  final String customerId;

  /// The week numbers this payment corresponds to (1-indexed).
  final List<int> weekNumbers;

  /// Date on which the payment was collected.
  final DateTime paymentDate;

  /// Amount collected in this payment.
  final double amount;

  /// Mode of payment (Cash, UPI, Bank Transfer, Cheque, Other).
  final String paymentMode;

  /// Optional notes or remarks about the payment.
  final String? remarks;

  /// Customer's full name – populated from JOIN queries, not stored.
  final String? customerName;

  /// Timestamp when the payment record was created.
  final DateTime createdAt;

  /// Creates a new [Payment] instance.
  const Payment({
    this.id,
    required this.customerId,
    required this.weekNumbers,
    required this.paymentDate,
    required this.amount,
    required this.paymentMode,
    this.remarks,
    this.customerName,
    required this.createdAt,
  });

  // ---------------------------------------------------------------------------
  // Serialization
  // ---------------------------------------------------------------------------

  /// Constructs a [Payment] from a SQLite row map.
  ///
  /// The map may include a `customerName` key from a JOIN query.
  factory Payment.fromMap(Map<String, dynamic> map, {String? id}) {
    return Payment(
      id: id ?? map['id'] as String?,
      customerId: map['customerId'] as String? ?? '',
      weekNumbers: _parseWeekList(map['weekNumbers']) ??
          (map['weekNumber'] != null ? [(map['weekNumber'] as num).toInt()] : []), // Fallback for old data
      paymentDate: map['paymentDate'] != null ? DateTime.parse(map['paymentDate'] as String) : DateTime.now(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMode: map['paymentMode'] as String? ?? 'Cash',
      remarks: map['remarks'] as String?,
      customerName: map['customerName'] as String?,
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt'] as String) : DateTime.now(),
    );
  }

  static List<int>? _parseWeekList(dynamic value) {
    if (value == null) return null;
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
  ///
  /// The [customerName] field is intentionally excluded because it is
  /// derived from the customers table and should not be stored in the
  /// payments table.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customerId': customerId,
      'weekNumbers': jsonEncode(weekNumbers),
      'paymentDate': paymentDate.toIso8601String(),
      'amount': amount,
      'paymentMode': paymentMode,
      'remarks': remarks,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Returns a copy of this [Payment] with the given fields replaced.
  Payment copyWith({
    String? id,
    String? customerId,
    List<int>? weekNumbers,
    DateTime? paymentDate,
    double? amount,
    String? paymentMode,
    String? remarks,
    String? customerName,
    DateTime? createdAt,
  }) {
    return Payment(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      weekNumbers: weekNumbers ?? this.weekNumbers,
      paymentDate: paymentDate ?? this.paymentDate,
      amount: amount ?? this.amount,
      paymentMode: paymentMode ?? this.paymentMode,
      remarks: remarks ?? this.remarks,
      customerName: customerName ?? this.customerName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'Payment(id: $id, customerId: $customerId, weeks: $weekNumbers, '
      'amount: $amount, mode: $paymentMode)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Payment && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
