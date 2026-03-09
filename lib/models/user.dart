import 'package:uuid/uuid.dart';
import 'contribution.dart';

/// Represents a User in the system
/// Users can subscribe to churches, view history, and make contributions
class User {
  /// Unique identifier for the user
  final String id;

  /// User's full name
  final String name;

  /// User's email address
  final String email;

  /// User's phone number
  final String phone;

  /// User's role in the system (e.g., 'member', 'admin', 'superadmin')
  final String role;

  /// Date when the user account was created
  final DateTime createdAt;

  /// Date when the user account was last updated
  final DateTime updatedAt;

  User({
    String? id,
    required this.name,
    required this.email,
    required this.phone,
    this.role = 'member',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Creates a copy of this User with the given fields replaced
  User copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the User object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Creates a User object from a JSON map
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String?,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      role: json['role'] as String? ?? 'member',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  /// Subscribes the user to a church
  /// [churchId] - The ID of the church to subscribe to
  void subscribeToChurch(String churchId) {
    // This method would typically interact with a repository or service
    // to create a Subscription linking this user to the specified church
    // Implementation depends on your state management solution
  }

  /// Contributes an amount to a specific quest
  /// [questId] - The ID of the quest to contribute to
  /// [amount] - The amount to contribute
  /// Returns the created Contribution object
  Contribution contribute({
    required String questId,
    required double amount,
  }) {
    // This method would typically interact with a repository or service
    // to create a Contribution for this user
    // Implementation depends on your state management solution
    return Contribution(
      userId: id,
      questId: questId,
      amount: amount,
    );
  }

  /// Retrieves the contribution history for this user
  /// Returns a list of Contribution objects
  Future<List<Contribution>> viewHistory() async {
    // This method would typically interact with a repository or service
    // to fetch the user's contribution history
    // Implementation depends on your state management solution
    return [];
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is User &&
        other.id == id &&
        other.name == name &&
        other.email == email &&
        other.phone == phone &&
        other.role == role;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        email.hashCode ^
        phone.hashCode ^
        role.hashCode;
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email, role: $role)';
  }
}
