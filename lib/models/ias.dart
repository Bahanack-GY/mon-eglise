import 'package:uuid/uuid.dart';

/// Represents IAS (Internal Administration System) - the platform management entity
/// IAS handles commission calculations and overall system administration
class IAS {
  /// Unique identifier for the IAS instance
  final String id;

  /// Name of the IAS/platform
  final String name;

  IAS({
    String? id,
    required this.name,
  }) : id = id ?? const Uuid().v4();

  /// Creates a copy of this IAS with the given fields replaced
  IAS copyWith({
    String? id,
    String? name,
  }) {
    return IAS(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  /// Calculates the commission amount for a given transaction
  /// [amount] - The total transaction amount
  /// Returns the calculated commission amount based on the commission rate
  double calculateCommission(double amount) {
    // Default commission rate is 5%
    // This can be made configurable based on business rules
    const double commissionRate = 0.05;

    if (amount <= 0) {
      return 0.0;
    }

    return amount * commissionRate;
  }

  /// Calculates the commission with a custom rate
  /// [amount] - The total transaction amount
  /// [rate] - The commission rate (e.g., 0.05 for 5%)
  /// Returns the calculated commission amount
  double calculateCommissionWithRate(double amount, double rate) {
    if (amount <= 0 || rate < 0 || rate > 1) {
      return 0.0;
    }

    return amount * rate;
  }

  /// Calculates the net amount after deducting commission
  /// [amount] - The total transaction amount
  /// Returns the net amount after commission deduction
  double calculateNetAmount(double amount) {
    final commission = calculateCommission(amount);
    return amount - commission;
  }

  /// Gets the commission breakdown for an amount
  /// [amount] - The total transaction amount
  /// Returns a map with commission details
  Map<String, double> getCommissionBreakdown(double amount) {
    final commission = calculateCommission(amount);
    final netAmount = amount - commission;
    final commissionPercentage = (commission / amount) * 100;

    return {
      'totalAmount': amount,
      'commission': commission,
      'netAmount': netAmount,
      'commissionPercentage': commissionPercentage,
    };
  }

  /// Converts the IAS object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  /// Creates an IAS object from a JSON map
  factory IAS.fromJson(Map<String, dynamic> json) {
    return IAS(
      id: json['id'] as String?,
      name: json['name'] as String,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is IAS && other.id == id && other.name == name;
  }

  @override
  int get hashCode {
    return id.hashCode ^ name.hashCode;
  }

  @override
  String toString() {
    return 'IAS(id: $id, name: $name)';
  }
}
