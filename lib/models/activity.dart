/// Activity types enum
enum ActivityType {
  prayerRecall('prayer_recall'),
  verse('verse'),
  onlinePrayer('online_prayer');

  final String value;
  const ActivityType(this.value);

  static ActivityType fromString(String value) {
    return ActivityType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ActivityType.prayerRecall,
    );
  }
}

/// Activity target types enum
enum ActivityTargetType {
  individual('individual'),
  group('group'),
  all('all');

  final String value;
  const ActivityTargetType(this.value);

  static ActivityTargetType fromString(String value) {
    return ActivityTargetType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ActivityTargetType.all,
    );
  }
}

/// Represents an Activity (prayer recall, verse, online prayer)
class Activity {
  /// Unique identifier for the activity
  final String id;

  /// ID of the church this activity belongs to
  final String churchId;

  /// Church name (from relation)
  final String? churchName;

  /// ID of the user who created this activity
  final String createdById;

  /// Creator name (from relation)
  final String? createdByName;

  /// Type of activity
  final ActivityType type;

  /// Target type (individual, group, all)
  final ActivityTargetType targetType;

  /// Title of the activity
  final String title;

  /// Content/description of the activity
  final String content;

  /// Reminder time for prayer recalls (HH:mm format)
  final String? reminderTime;

  /// Whether the activity is active (for prayer recalls)
  final bool isActive;

  /// Meeting link for online prayers
  final String? meetingLink;

  /// Meeting date/time for online prayers
  final DateTime? meetingDate;

  /// Verse reference for verses (e.g., "John 3:16")
  final String? verseReference;

  /// Whether the activity is published
  final bool isPublished;

  /// Scheduled date/time for future activities
  final DateTime? scheduledAt;

  /// When the activity was created
  final DateTime createdAt;

  /// When the activity was last updated
  final DateTime updatedAt;

  Activity({
    required this.id,
    required this.churchId,
    this.churchName,
    required this.createdById,
    this.createdByName,
    required this.type,
    required this.targetType,
    required this.title,
    required this.content,
    this.reminderTime,
    this.isActive = true,
    this.meetingLink,
    this.meetingDate,
    this.verseReference,
    this.isPublished = true,
    this.scheduledAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a copy of this Activity with the given fields replaced
  Activity copyWith({
    String? id,
    String? churchId,
    String? churchName,
    String? createdById,
    String? createdByName,
    ActivityType? type,
    ActivityTargetType? targetType,
    String? title,
    String? content,
    String? reminderTime,
    bool? isActive,
    String? meetingLink,
    DateTime? meetingDate,
    String? verseReference,
    bool? isPublished,
    DateTime? scheduledAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Activity(
      id: id ?? this.id,
      churchId: churchId ?? this.churchId,
      churchName: churchName ?? this.churchName,
      createdById: createdById ?? this.createdById,
      createdByName: createdByName ?? this.createdByName,
      type: type ?? this.type,
      targetType: targetType ?? this.targetType,
      title: title ?? this.title,
      content: content ?? this.content,
      reminderTime: reminderTime ?? this.reminderTime,
      isActive: isActive ?? this.isActive,
      meetingLink: meetingLink ?? this.meetingLink,
      meetingDate: meetingDate ?? this.meetingDate,
      verseReference: verseReference ?? this.verseReference,
      isPublished: isPublished ?? this.isPublished,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the Activity object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'churchId': churchId,
      'churchName': churchName,
      'createdById': createdById,
      'createdByName': createdByName,
      'type': type.value,
      'targetType': targetType.value,
      'title': title,
      'content': content,
      'reminderTime': reminderTime,
      'isActive': isActive,
      'meetingLink': meetingLink,
      'meetingDate': meetingDate?.toIso8601String(),
      'verseReference': verseReference,
      'isPublished': isPublished,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Creates an Activity object from a JSON map
  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as String,
      churchId:
          json['churchId'] as String? ?? json['church']?['id'] as String? ?? '',
      churchName: json['church']?['name'] as String?,
      createdById:
          json['createdById'] as String? ??
          json['createdBy']?['id'] as String? ??
          '',
      createdByName: json['createdBy']?['name'] as String?,
      type: ActivityType.fromString(json['type'] as String),
      targetType: ActivityTargetType.fromString(
        json['targetType'] as String? ?? 'all',
      ),
      title: json['title'] as String,
      content: json['content'] as String,
      reminderTime: json['reminderTime'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      meetingLink: json['meetingLink'] as String?,
      meetingDate: json['meetingDate'] != null
          ? DateTime.parse(json['meetingDate'] as String)
          : null,
      verseReference: json['verseReference'] as String?,
      isPublished: json['isPublished'] as bool? ?? true,
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.parse(json['scheduledAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// Get display icon path for activity type
  String get iconPath {
    switch (type) {
      case ActivityType.prayerRecall:
        return 'assets/images/prayer_recall.png';
      case ActivityType.verse:
        return 'assets/images/verse.png';
      case ActivityType.onlinePrayer:
        return 'assets/images/online_prayer.png';
    }
  }

  /// Get display color for activity type
  int get colorValue {
    switch (type) {
      case ActivityType.prayerRecall:
        return 0xFF125777; // Main Teal
      case ActivityType.verse:
        return 0xFF3585A6; // Lighter Teal
      case ActivityType.onlinePrayer:
        return 0xFF0A384F; // Darker Teal
    }
  }

  /// Check if activity is upcoming (scheduled for future)
  bool get isUpcoming {
    if (scheduledAt == null) return false;
    return scheduledAt!.isAfter(DateTime.now());
  }

  /// Check if activity is past (scheduled date has passed)
  bool get isPast {
    if (scheduledAt == null) return false;
    return scheduledAt!.isBefore(DateTime.now());
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Activity &&
        other.id == id &&
        other.churchId == churchId &&
        other.type == type &&
        other.title == title;
  }

  @override
  int get hashCode {
    return id.hashCode ^ churchId.hashCode ^ type.hashCode ^ title.hashCode;
  }

  @override
  String toString() {
    return 'Activity(id: $id, type: $type, title: $title)';
  }
}
