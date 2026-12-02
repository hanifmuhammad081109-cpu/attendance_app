import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Attendance and Leave Request Models (Zoho People style)

class AttendanceModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String userStudentId;
  final String department;
  final String date; // Format: yyyy-MM-dd
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String status; // 'present', 'late', 'half_day', 'absent', 'on_leave'
  final String workMode; // 'office', 'remote', 'field'
  final String? notes;
  final String? location;
  final double totalHours;

  AttendanceModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userStudentId,
    required this.department,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.workMode = 'office',
    this.notes,
    this.location,
    this.totalHours = 0.0,
  });

  bool get isCheckedIn => checkInTime != null && checkOutTime == null;
  bool get isCheckedOut => checkOutTime != null;

  String get formattedCheckIn {
    if (checkInTime == null) return '--:--';
    return DateFormat('HH:mm').format(checkInTime!);
  }

  String get formattedCheckOut {
    if (checkOutTime == null) return '--:--';
    return DateFormat('HH:mm').format(checkOutTime!);
  }

  String get formattedDuration {
    if (totalHours > 0) {
      final hours = totalHours.floor();
      final minutes = ((totalHours - hours) * 60).round();
      return '${hours}j ${minutes}m';
    } else if (isCheckedIn && checkInTime != null) {
      final diff = DateTime.now().difference(checkInTime!);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      return '${hours}j ${minutes}m (Aktif)';
    }
    return '0j 0m';
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'present':
        return 'Hadir (Tepat Waktu)';
      case 'late':
        return 'Terlambat';
      case 'half_day':
        return 'Setengah Hari';
      case 'on_leave':
        return 'Izin / Cuti';
      case 'absent':
        return 'Alpa / Tidak Hadir';
      default:
        return 'Hadir';
    }
  }

  Color get statusColor {
    switch (status.toLowerCase()) {
      case 'present':
        return const Color(0xFF10B981); // Emerald Green
      case 'late':
        return const Color(0xFFF59E0B); // Amber Orange
      case 'half_day':
        return const Color(0xFF3B82F6); // Blue
      case 'on_leave':
        return const Color(0xFF8B5CF6); // Purple
      case 'absent':
        return const Color(0xFFEF4444); // Red
      default:
        return const Color(0xFF6B7280);
    }
  }

  String get workModeLabel {
    switch (workMode.toLowerCase()) {
      case 'office':
        return 'Di Kantor / Sekolah';
      case 'remote':
        return 'Remote (WFH)';
      case 'field':
        return 'Tugas Lapangan';
      default:
        return 'Office';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'userStudentId': userStudentId,
      'department': department,
      'date': date,
      'checkInTime': checkInTime?.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
      'status': status,
      'workMode': workMode,
      'notes': notes ?? '',
      'location': location ?? '',
      'totalHours': totalHours,
    };
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is String) return DateTime.tryParse(val);
      try {
        return val.toDate(); // Firestore Timestamp
      } catch (_) {
        return null;
      }
    }

    return AttendanceModel(
      id: id,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userEmail: map['userEmail'] ?? '',
      userStudentId: map['userStudentId'] ?? '',
      department: map['department'] ?? '',
      date: map['date'] ?? '',
      checkInTime: parseDate(map['checkInTime']),
      checkOutTime: parseDate(map['checkOutTime']),
      status: map['status'] ?? 'present',
      workMode: map['workMode'] ?? 'office',
      notes: map['notes'],
      location: map['location'],
      totalHours: (map['totalHours'] as num?)?.toDouble() ?? 0.0,
    );
  }

  AttendanceModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? userStudentId,
    String? department,
    String? date,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    String? status,
    String? workMode,
    String? notes,
    String? location,
    double? totalHours,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userStudentId: userStudentId ?? this.userStudentId,
      department: department ?? this.department,
      date: date ?? this.date,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      status: status ?? this.status,
      workMode: workMode ?? this.workMode,
      notes: notes ?? this.notes,
      location: location ?? this.location,
      totalHours: totalHours ?? this.totalHours,
    );
  }
}

class LeaveRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userStudentId;
  final String department;
  final String leaveType; // 'Sakit', 'Cuti Tahunan', 'Izin Pribadi', 'Tugas Luar'
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime appliedAt;
  final String? approvedBy;
  final String? reviewNotes;

  LeaveRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userStudentId,
    required this.department,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.status = 'pending',
    required this.appliedAt,
    this.approvedBy,
    this.reviewNotes,
  });

  int get durationDays => endDate.difference(startDate).inDays + 1;

  Color get statusColor {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFF10B981);
      case 'rejected':
        return const Color(0xFFEF4444);
      case 'pending':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Disetujui';
      case 'rejected':
        return 'Ditolak';
      case 'pending':
      default:
        return 'Menunggu Persetujuan';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userStudentId': userStudentId,
      'department': department,
      'leaveType': leaveType,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'reason': reason,
      'status': status,
      'appliedAt': appliedAt.toIso8601String(),
      'approvedBy': approvedBy ?? '',
      'reviewNotes': reviewNotes ?? '',
    };
  }

  factory LeaveRequestModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime parseDate(dynamic val, DateTime fallback) {
      if (val == null) return fallback;
      if (val is String) return DateTime.tryParse(val) ?? fallback;
      try {
        return val.toDate();
      } catch (_) {
        return fallback;
      }
    }

    final now = DateTime.now();
    return LeaveRequestModel(
      id: id,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userStudentId: map['userStudentId'] ?? '',
      department: map['department'] ?? '',
      leaveType: map['leaveType'] ?? 'Izin Pribadi',
      startDate: parseDate(map['startDate'], now),
      endDate: parseDate(map['endDate'], now),
      reason: map['reason'] ?? '',
      status: map['status'] ?? 'pending',
      appliedAt: parseDate(map['appliedAt'], now),
      approvedBy: map['approvedBy'],
      reviewNotes: map['reviewNotes'],
    );
  }
}
