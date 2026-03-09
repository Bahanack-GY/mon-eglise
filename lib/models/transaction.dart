import 'package:uuid/uuid.dart';

/// Represents a financial Transaction in the system
/// Transactions track money movement between contributions and churches
class Transaction {
  /// Unique identifier for the transaction
  final String id;

  /// ID of the contribution linked to this transaction
  final String contributionId;

  /// Amount of the transaction
  final double amount;

  /// Amount allocated to the church (after commission)
  final double churchNetAmount;

  /// Amount deducted as commission to IAS (platform fee)
  final double iasAmount;

  /// Date when the transaction was created/processed
  final DateTime createdAt;

  Transaction({
    String? id,
    required this.contributionId,
    required this.amount,
    required this.churchNetAmount,
    required this.iasAmount,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Creates a Transaction from a contribution amount and commission rate
  /// [contributionId] - The ID of the contribution
  /// [amount] - The total contribution amount
  /// [commissionRate] - The commission rate (e.g., 0.05 for 5%)
  factory Transaction.fromContribution({
    required String contributionId,
    required double amount,
    required double commissionRate,
    DateTime? createdAt,
  }) {
    final iasAmount = amount * commissionRate;
    final churchNetAmount = amount - iasAmount;

    return Transaction(
      contributionId: contributionId,
      amount: amount,
      churchNetAmount: churchNetAmount,
      iasAmount: iasAmount,
      createdAt: createdAt,
    );
  }

  /// Creates a copy of this Transaction with the given fields replaced
  Transaction copyWith({
    String? id,
    String? contributionId,
    double? amount,
    double? churchNetAmount,
    double? iasAmount,
    DateTime? createdAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      contributionId: contributionId ?? this.contributionId,
      amount: amount ?? this.amount,
      churchNetAmount: churchNetAmount ?? this.churchNetAmount,
      iasAmount: iasAmount ?? this.iasAmount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Calculates the commission percentage for this transaction
  double get commissionPercentage {
    if (amount == 0) return 0.0;
    return (iasAmount / amount) * 100;
  }

  /// Converts the Transaction object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'contributionId': contributionId,
      'amount': amount,
      'churchNetAmount': churchNetAmount,
      'iasAmount': iasAmount,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Creates a Transaction object from a JSON map
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String?,
      contributionId: json['contributionId'] as String,
      amount: (json['amount'] as num).toDouble(),
      churchNetAmount: (json['churchNetAmount'] as num).toDouble(),
      iasAmount: (json['iasAmount'] as num).toDouble(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Transaction &&
        other.id == id &&
        other.contributionId == contributionId &&
        other.amount == amount &&
        other.churchNetAmount == churchNetAmount &&
        other.iasAmount == iasAmount;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        contributionId.hashCode ^
        amount.hashCode ^
        churchNetAmount.hashCode ^
        iasAmount.hashCode;
  }

  @override
  String toString() {
    return 'Transaction(id: $id, amount: $amount, churchNet: $churchNetAmount, ias: $iasAmount)';
  }
}
