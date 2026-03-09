import 'package:uuid/uuid.dart';

/// Represents a Subscription linking a User to a Church
/// Users subscribe to churches to receive updates and participate in activities
class Subscription {
  /// Unique identifier for the subscription
  final String id;

  /// ID of the user who subscribed
  final String userId;

  /// ID of the church being subscribed to
  final String churchId;

  /// Date when the subscription was created
  final DateTime subscribedAt;

  Subscription({
    String? id,
    required this.userId,
    required this.churchId,
    DateTime? subscribedAt,
  })  : id = id ?? const Uuid().v4(),
        subscribedAt = subscribedAt ?? DateTime.now();

  /// Creates a copy of this Subscription with the given fields replaced
  Subscription copyWith({
    String? id,
    String? userId,
    String? churchId,
    DateTime? subscribedAt,
  }) {
    return Subscription(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      churchId: churchId ?? this.churchId,
      subscribedAt: subscribedAt ?? this.subscribedAt,
    );
  }

  /// Converts the Subscription object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'churchId': churchId,
      'subscribedAt': subscribedAt.toIso8601String(),
    };
  }

  /// Creates a Subscription object from a JSON map
  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      id: json['id'] as String?,
      userId: json['userId'] as String,
      churchId: json['churchId'] as String,
      subscribedAt: json['subscribedAt'] != null
          ? DateTime.parse(json['subscribedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Subscription &&
        other.id == id &&
        other.userId == userId &&
        other.churchId == churchId;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode ^ churchId.hashCode;
  }

  @override
  String toString() {
    return 'Subscription(id: $id, userId: $userId, churchId: $churchId)';
  }
}
