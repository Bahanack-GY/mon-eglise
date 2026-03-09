import 'package:uuid/uuid.dart';

/// Represents a Publication from a church
/// Publications are announcements or content shared by churches
class Publication {
  /// Unique identifier for the publication
  final String id;

  /// ID of the church that created this publication
  final String churchId;

  /// Title of the publication
  final String title;

  /// Content/body of the publication
  final String content;

  /// Date when the publication was created
  final DateTime createdAt;

  /// Date when the publication was last updated
  final DateTime updatedAt;

  Publication({
    String? id,
    required this.churchId,
    required this.title,
    required this.content,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Creates a copy of this Publication with the given fields replaced
  Publication copyWith({
    String? id,
    String? churchId,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Publication(
      id: id ?? this.id,
      churchId: churchId ?? this.churchId,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the Publication object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'churchId': churchId,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Creates a Publication object from a JSON map
  factory Publication.fromJson(Map<String, dynamic> json) {
    return Publication(
      id: json['id'] as String?,
      churchId: json['churchId'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Publication &&
        other.id == id &&
        other.churchId == churchId &&
        other.title == title &&
        other.content == content;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        churchId.hashCode ^
        title.hashCode ^
        content.hashCode;
  }

  @override
  String toString() {
    return 'Publication(id: $id, title: $title, churchId: $churchId)';
  }
}
