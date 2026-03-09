import 'package:uuid/uuid.dart';

/// Represents a Notification sent to users
/// Notifications inform users about subscription updates, contributions, and other events
class Notification {
  /// Unique identifier for the notification
  final String id;

  /// ID of the subscription related to this notification (optional)
  final String? subscriptionId;

  /// Title of the notification
  final String title;

  /// Message content of the notification
  final String message;

  /// Date when the notification was sent
  final DateTime sentAt;

  /// Whether the notification has been read by the user
  final bool isRead;

  Notification({
    String? id,
    this.subscriptionId,
    required this.title,
    required this.message,
    DateTime? sentAt,
    this.isRead = false,
  })  : id = id ?? const Uuid().v4(),
        sentAt = sentAt ?? DateTime.now();

  /// Creates a copy of this Notification with the given fields replaced
  Notification copyWith({
    String? id,
    String? subscriptionId,
    String? title,
    String? message,
    DateTime? sentAt,
    bool? isRead,
  }) {
    return Notification(
      id: id ?? this.id,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      title: title ?? this.title,
      message: message ?? this.message,
      sentAt: sentAt ?? this.sentAt,
      isRead: isRead ?? this.isRead,
    );
  }

  /// Marks this notification as read
  Notification markAsRead() {
    return copyWith(isRead: true);
  }

  /// Converts the Notification object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subscriptionId': subscriptionId,
      'title': title,
      'message': message,
      'sentAt': sentAt.toIso8601String(),
      'isRead': isRead,
    };
  }

  /// Creates a Notification object from a JSON map
  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'] as String?,
      subscriptionId: json['subscriptionId'] as String?,
      title: json['title'] as String,
      message: json['message'] as String,
      sentAt: json['sentAt'] != null
          ? DateTime.parse(json['sentAt'] as String)
          : null,
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Notification &&
        other.id == id &&
        other.subscriptionId == subscriptionId &&
        other.title == title &&
        other.message == message &&
        other.isRead == isRead;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        subscriptionId.hashCode ^
        title.hashCode ^
        message.hashCode ^
        isRead.hashCode;
  }

  @override
  String toString() {
    return 'Notification(id: $id, title: $title, isRead: $isRead)';
  }
}
