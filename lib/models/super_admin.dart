import 'package:uuid/uuid.dart';
import 'church.dart';

/// Represents a SuperAdmin in the system
/// SuperAdmins have elevated privileges to manage churches and the overall system
class SuperAdmin {
  /// Unique identifier for the super admin
  final String id;

  /// ID of the user account associated with this super admin
  final String userId;

  SuperAdmin({
    String? id,
    required this.userId,
  }) : id = id ?? const Uuid().v4();

  /// Creates a copy of this SuperAdmin with the given fields replaced
  SuperAdmin copyWith({
    String? id,
    String? userId,
  }) {
    return SuperAdmin(
      id: id ?? this.id,
      userId: userId ?? this.userId,
    );
  }

  /// Validates a church for approval in the system
  /// [churchId] - The ID of the church to validate
  /// Returns true if validation is successful
  Future<bool> validateChurch(String churchId) async {
    // This method would typically:
    // 1. Verify church documentation
    // 2. Check registration details
    // 3. Validate contact information
    // 4. Update church status to 'approved' or 'rejected'
    // Implementation depends on your business logic and state management

    return true;
  }

  /// Manages the directory of churches in the system
  /// Returns a list of all churches
  Future<List<Church>> manageDirectory() async {
    // This method would typically interact with a repository or service
    // to retrieve and manage all churches in the system
    // Implementation depends on your state management solution

    return [];
  }

  /// Converts the SuperAdmin object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
    };
  }

  /// Creates a SuperAdmin object from a JSON map
  factory SuperAdmin.fromJson(Map<String, dynamic> json) {
    return SuperAdmin(
      id: json['id'] as String?,
      userId: json['userId'] as String,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is SuperAdmin && other.id == id && other.userId == userId;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode;
  }

  @override
  String toString() {
    return 'SuperAdmin(id: $id, userId: $userId)';
  }
}
