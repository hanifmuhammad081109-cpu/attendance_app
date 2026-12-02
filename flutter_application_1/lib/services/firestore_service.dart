import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/attendance_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _usersRef => _firestore.collection('users');
  CollectionReference get _attendancesRef => _firestore.collection('attendances');
  CollectionReference get _leaveRequestsRef => _firestore.collection('leave_requests');

  // Format date helper: yyyy-MM-dd
  String getTodayDateString([DateTime? date]) {
    final target = date ?? DateTime.now();
    return DateFormat('yyyy-MM-dd').format(target);
  }

  // ==========================================
  // ATTENDANCE METHODS
  // ==========================================

  // Stream today's attendance for a specific user
  Stream<AttendanceModel?> streamTodayAttendance(String userId) {
    final todayStr = getTodayDateString();
    final docId = '${userId}_$todayStr';
    return _attendancesRef.doc(docId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return AttendanceModel.fromMap(
        snapshot.data() as Map<String, dynamic>,
        snapshot.id,
      );
    });
  }

  // Get today's attendance for a specific user
  Future<AttendanceModel?> getTodayAttendance(String userId) async {
    final todayStr = getTodayDateString();
    final docId = '${userId}_$todayStr';
    final doc = await _attendancesRef.doc(docId).get();
    if (doc.exists && doc.data() != null) {
      return AttendanceModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  // Check In
  Future<AttendanceModel> checkIn({
    required UserModel user,
    required String workMode,
    String? notes,
    String? location,
  }) async {
    final now = DateTime.now();
    final todayStr = getTodayDateString(now);
    final docId = '${user.uid}_$todayStr';

    // Verify if already checked in today
    final existingDoc = await _attendancesRef.doc(docId).get();
    if (existingDoc.exists) {
      final existingData = AttendanceModel.fromMap(
        existingDoc.data() as Map<String, dynamic>,
        existingDoc.id,
      );
      if (existingData.checkInTime != null) {
        throw 'Anda sudah melakukan check-in untuk hari ini pada jam ${existingData.formattedCheckIn}';
      }
    }

    // Zoho Attendance Logic: Standard start 08:30. If check in > 08:30 AM -> Late
    String status = 'present';
    final lateThreshold = DateTime(now.year, now.month, now.day, 8, 30);
    if (now.isAfter(lateThreshold)) {
      status = 'late';
    }

    final attendance = AttendanceModel(
      id: docId,
      userId: user.uid,
      userName: user.name,
      userEmail: user.email,
      userStudentId: user.studentId,
      department: user.department,
      date: todayStr,
      checkInTime: now,
      checkOutTime: null,
      status: status,
      workMode: workMode,
      notes: notes,
      location: location ?? 'Kantor / Kampus Utama',
      totalHours: 0.0,
    );

    await _attendancesRef.doc(docId).set(attendance.toMap());
    return attendance;
  }

  // Check Out
  Future<AttendanceModel> checkOut(String userId) async {
    final now = DateTime.now();
    final todayStr = getTodayDateString(now);
    final docId = '${userId}_$todayStr';

    final doc = await _attendancesRef.doc(docId).get();
    if (!doc.exists || doc.data() == null) {
      throw 'Data check-in hari ini belum ditemukan. Silakan check-in terlebih dahulu.';
    }

    final currentData = AttendanceModel.fromMap(
      doc.data() as Map<String, dynamic>,
      doc.id,
    );

    if (currentData.checkInTime == null) {
      throw 'Anda belum melakukan check-in hari ini.';
    }

    if (currentData.checkOutTime != null) {
      throw 'Anda sudah melakukan check-out hari ini pada jam ${currentData.formattedCheckOut}.';
    }

    // Calculate total hours
    final diff = now.difference(currentData.checkInTime!);
    final totalHours = double.parse((diff.inMinutes / 60.0).toStringAsFixed(2));

    final updated = currentData.copyWith(
      checkOutTime: now,
      totalHours: totalHours,
    );

    await _attendancesRef.doc(docId).update({
      'checkOutTime': now.toIso8601String(),
      'totalHours': totalHours,
    });

    return updated;
  }

  // Stream user's attendance history
  Stream<List<AttendanceModel>> streamUserAttendanceHistory(String userId) {
    return _attendancesRef
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      // Sort in memory by date desc to avoid complex index requirements
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // Stream all attendances for today (for Admin/Teacher dashboard & monitoring)
  Stream<List<AttendanceModel>> streamTodayAllAttendances() {
    final todayStr = getTodayDateString();
    return _attendancesRef
        .where('date', isEqualTo: todayStr)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) {
        if (a.checkInTime == null) return 1;
        if (b.checkInTime == null) return -1;
        return b.checkInTime!.compareTo(a.checkInTime!);
      });
      return list;
    });
  }

  // Get all attendances by date range (for Reports)
  Future<List<AttendanceModel>> getAttendancesByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startStr = DateFormat('yyyy-MM-dd').format(startDate);
    final endStr = DateFormat('yyyy-MM-dd').format(endDate);

    final snapshot = await _attendancesRef
        .where('date', isGreaterThanOrEqualTo: startStr)
        .where('date', isLessThanOrEqualTo: endStr)
        .get();

    final list = snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // ==========================================
  // LEAVE / PERMISSION REQUEST METHODS
  // ==========================================

  // Submit leave request
  Future<void> submitLeaveRequest(LeaveRequestModel request) async {
    final docRef = _leaveRequestsRef.doc();
    final newRequest = LeaveRequestModel(
      id: docRef.id,
      userId: request.userId,
      userName: request.userName,
      userStudentId: request.userStudentId,
      department: request.department,
      leaveType: request.leaveType,
      startDate: request.startDate,
      endDate: request.endDate,
      reason: request.reason,
      status: 'pending',
      appliedAt: DateTime.now(),
    );
    await docRef.set(newRequest.toMap());
  }

  // Stream user's leave requests
  Stream<List<LeaveRequestModel>> streamUserLeaveRequests(String userId) {
    return _leaveRequestsRef
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => LeaveRequestModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return list;
    });
  }

  // Stream all leave requests (for Teacher/Admin)
  Stream<List<LeaveRequestModel>> streamAllLeaveRequests() {
    return _leaveRequestsRef.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => LeaveRequestModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return list;
    });
  }

  // Update leave request status (Approve / Reject)
  Future<void> updateLeaveRequestStatus({
    required String requestId,
    required String status, // 'approved' or 'rejected'
    String? reviewNotes,
    String? approvedBy,
  }) async {
    await _leaveRequestsRef.doc(requestId).update({
      'status': status,
      'reviewNotes': reviewNotes ?? '',
      'approvedBy': approvedBy ?? '',
    });
  }

  // ==========================================
  // USER MANAGEMENT METHODS
  // ==========================================

  // Stream all registered users
  Stream<List<UserModel>> streamAllUsers() {
    return _usersRef.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // Update user profile or role
  Future<void> updateUser(UserModel user) async {
    await _usersRef.doc(user.uid).update(user.toMap());
  }

  // Delete user document
  Future<void> deleteUser(String uid) async {
    await _usersRef.doc(uid).delete();
  }
}
