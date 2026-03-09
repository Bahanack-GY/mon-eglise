import 'package:uuid/uuid.dart';

/// Represents a Contribution made by a user to a quest
/// Contributions track financial support from users to church quests/campaigns
class Contribution {
  /// Unique identifier for the contribution
  final String id;

  /// ID of the user who made the contribution
  final String userId;

  /// ID of the quest being contributed to
  final String questId;

  /// Amount contributed
  final double amount;

  /// Date when the contribution was made
  final DateTime date;

  Contribution({
    String? id,
    required this.userId,
    required this.questId,
    required this.amount,
    DateTime? date,
  })  : id = id ?? const Uuid().v4(),
        date = date ?? DateTime.now();

  /// Creates a copy of this Contribution with the given fields replaced
  Contribution copyWith({
    String? id,
    String? userId,
    String? questId,
    double? amount,
    DateTime? date,
  }) {
    return Contribution(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      questId: questId ?? this.questId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
    );
  }

  /// Converts the Contribution object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'questId': questId,
      'amount': amount,
      'date': date.toIso8601String(),
    };
  }

  /// Creates a Contribution object from a JSON map
  factory Contribution.fromJson(Map<String, dynamic> json) {
    return Contribution(
      id: json['id'] as String?,
      userId: json['userId'] as String,
      questId: json['questId'] as String,
      amount: (json['amount'] as num).toDouble(),
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Contribution &&
        other.id == id &&
        other.userId == userId &&
        other.questId == questId &&
        other.amount == amount;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        questId.hashCode ^
        amount.hashCode;
  }

  @override
  String toString() {
    return 'Contribution(id: $id, userId: $userId, questId: $questId, amount: $amount)';
  }
}
