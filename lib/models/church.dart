import 'package:uuid/uuid.dart';

/// Represents a Church entity in the system
/// Manages church information, publications, and subscriptions
class Church {
  /// Unique identifier for the church
  final String id;

  /// Name of the church
  final String name;

  /// Physical address of the church
  final String address;

  /// Contact phone number
  final String phone;

  /// Contact email address
  final String email;

  /// Location/city information
  final String location;

  /// Type of the entity (CHURCH or PRAYER_GROUP)
  final String type;

  /// Date when the church was created in the system
  final DateTime createdAt;

  /// Date when the church information was last updated
  final DateTime updatedAt;

  Church({
    String? id,
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    required this.location,
    this.type = 'CHURCH',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Creates a copy of this Church with the given fields replaced
  Church copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    String? email,
    String? location,
    String? type,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Church(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      location: location ?? this.location,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts the Church object to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'email': email,
      'location': location,
      'type': type,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Creates a Church object from a JSON map
  factory Church.fromJson(Map<String, dynamic> json) {
    return Church(
      id: json['id'] as String?,
      name: json['name'] as String,
      address: json['address'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String,
      location: json['location'] as String,
      type: (json['type'] as String?) ?? 'CHURCH',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  /// Publishes information about this church
  /// Returns a Quest object with publication details
  void publishInfo({
    required String type,
    required String description,
    required double amount,
  }) {
    // This method would typically interact with a repository or service
    // to create a Quest linked to this church
    // Implementation depends on your state management solution
  }

  /// Initiates a Quest (fundraising campaign or event)
  /// Returns a Quest object
  void initiateQuest({
    required String type,
    required String description,
    required double amount,
  }) {}

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Church &&
        other.id == id &&
        other.name == name &&
        other.address == address &&
        other.phone == phone &&
        other.email == email &&
        other.location == location;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        address.hashCode ^
        phone.hashCode ^
        email.hashCode ^
        location.hashCode;
  }

  @override
  String toString() {
    return 'Church(id: $id, name: $name, location: $location, email: $email)';
  }
}
