import 'package:uuid/uuid.dart';

/// Represents a Quest (fundraising campaign or church event)
/// Quests can be created by churches to raise funds or organize events
class Quest {
  /// Unique identifier for the quest
  final String id;

  /// ID of the church that created this quest
  final String churchId;

  /// Type of quest (e.g., 'fundraising', 'event', 'mission')
  final String type;

  /// Detailed description of the quest
  final String description;

  /// Target amount to be raised (for fundraising quests)
  final double amount;

  /// Date when the quest was created
  final DateTime createdAt;

  /// Date when the quest was last updated
  final DateTime updatedAt;

  /// Repeating schedule for the quest (optional)
  /// Format: cron-like string or description (e.g., 'weekly', 'monthly')
  final DateTime? repeatedAt;

  Quest({
    String? id,
    required this.churchId,
    required this.type,
    required this.description,
    required this.amount,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.repeatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Creates a copy of this Quest with the given fields replaced
  Quest copyWith({
    String? id,
    String? churchId,
    String? type,
    String? description,
    double? amount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? repeatedAt,
  }) {
    return Quest(
      id: id ?? this.id,
      churchId: churchId ?? this.churchId,
      type: type ?? this.type,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      repeatedAt: repeatedAt ?? this.repeatedAt,
    );
  }

  /// Converts the Quest object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'churchId': churchId,
      'type': type,
      'description': description,
      'amount': amount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'repeatedAt': repeatedAt?.toIso8601String(),
    };
  }

  /// Creates a Quest object from a JSON map
  factory Quest.fromJson(Map<String, dynamic> json) {
    return Quest(
      id: json['id'] as String?,
      churchId: json['churchId'] as String,
      type: json['type'] as String,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      repeatedAt: json['repeatedAt'] != null
          ? DateTime.parse(json['repeatedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Quest &&
        other.id == id &&
        other.churchId == churchId &&
        other.type == type &&
        other.description == description &&
        other.amount == amount;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        churchId.hashCode ^
        type.hashCode ^
        description.hashCode ^
        amount.hashCode;
  }

  @override
  String toString() {
    return 'Quest(id: $id, type: $type, churchId: $churchId, amount: $amount)';
  }
}
