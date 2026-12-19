import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class ContactModel extends Equatable {
  final String id;
  final int? serverId;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? image;
  final String syncStatus;
  final bool isDeleted;
  final String updatedAt;

  const ContactModel({
    required this.id,
    this.serverId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image,
    this.syncStatus = 'synced',
    this.isDeleted = false,
    required this.updatedAt,
  });

  // Convert SQLite Map into ContactModel
  factory ContactModel.fromMap(Map<String, dynamic> map) {
    return ContactModel(
      id: map['id'] as String,
      serverId: map['server_id'] as int?,
      firstName: map['first_name'] as String,
      lastName: map['last_name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      image: map['image'] as String?,
      syncStatus: map['sync_status'] as String,
      isDeleted: (map['is_deleted'] as int) == 1,
      updatedAt: map['updated_at'] as String,
    );
  }

  // Convert ContactModel into SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'image': image,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
      'updated_at': updatedAt,
    };
  }

  // Convert DummyJSON API response into ContactModel
  factory ContactModel.fromApiJson(Map<String, dynamic> json) {
    return ContactModel(
      id: const Uuid().v4(),
      serverId: json['id'] as int?,
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      image: json['image']?.toString(),
      syncStatus: 'synced',
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    serverId,
    firstName,
    lastName,
    email,
    phone,
    image,
    syncStatus,
    isDeleted,
    updatedAt,
  ];
}
