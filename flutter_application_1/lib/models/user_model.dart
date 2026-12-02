// User Model for Zoho-style Attendance App
// Supports Student/Employee and Teacher/Admin roles

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role; // 'student' or 'admin' / 'teacher'
  final String studentId; // NIM / NIP / Employee ID
  final String department; // Class / Department / Division
  final String? phoneNumber;
  final String? avatarUrl;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.studentId,
    required this.department,
    this.phoneNumber,
    this.avatarUrl,
    this.createdAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin' || role.toLowerCase() == 'teacher';
  bool get isStudent => !isAdmin;

  String get displayRole {
    if (isAdmin) {
      return 'Guru / Administrator';
    }
    return 'Siswa / Karyawan';
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'studentId': studentId,
      'department': department,
      'phoneNumber': phoneNumber ?? '',
      'avatarUrl': avatarUrl ?? '',
      'createdAt': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    DateTime? parsedCreatedAt;
    if (map['createdAt'] != null) {
      if (map['createdAt'] is String) {
        parsedCreatedAt = DateTime.tryParse(map['createdAt']);
      } else {
        // If stored as Firestore Timestamp
        try {
          parsedCreatedAt = map['createdAt'].toDate();
        } catch (_) {}
      }
    }

    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'student',
      studentId: map['studentId'] ?? '',
      department: map['department'] ?? '',
      phoneNumber: map['phoneNumber'],
      avatarUrl: map['avatarUrl'],
      createdAt: parsedCreatedAt ?? DateTime.now(),
    );
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? studentId,
    String? department,
    String? phoneNumber,
    String? avatarUrl,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      studentId: studentId ?? this.studentId,
      department: department ?? this.department,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
