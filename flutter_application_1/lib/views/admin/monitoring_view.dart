import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';

class MonitoringView extends StatefulWidget {
  const MonitoringView({super.key});

  @override
  State<MonitoringView> createState() => _MonitoringViewState();
}

class _MonitoringViewState extends State<MonitoringView> {
  final _firestoreService = FirestoreService();
  final _searchController = TextEditingController();

  String _selectedFilter = 'all'; // 'all', 'checked_in', 'checked_out', 'absent'
  String _searchQuery = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Ticker to update elapsed time every 30 seconds
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Live Monitoring Kehadiran', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0.5,
      ),
      body: Column(
        children: [
          // Search & Filter Header (Zoho style)
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Cari nama siswa, NIM, atau departemen...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('all', 'Semua'),
                      const SizedBox(width: 8),
                      _buildFilterChip('checked_in', 'Sedang Bekerja (Active)'),
                      const SizedBox(width: 8),
                      _buildFilterChip('checked_out', 'Sudah Pulang'),
                      const SizedBox(width: 8),
                      _buildFilterChip('absent', 'Belum Presensi'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Live Stream List
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _firestoreService.streamAllUsers(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF1E3A8A)));
                }

                final users = userSnapshot.data ?? [];
                // Filter only students/employees
                final studentUsers = users.where((u) => u.isStudent).toList();

                return StreamBuilder<List<AttendanceModel>>(
                  stream: _firestoreService.streamTodayAllAttendances(),
                  builder: (context, attendanceSnapshot) {
                    final attendances = attendanceSnapshot.data ?? [];

                    // Map attendance by userId
                    final attendanceMap = <String, AttendanceModel>{};
                    for (var att in attendances) {
                      attendanceMap[att.userId] = att;
                    }

                    // Filter list by search query and selected filter
                    final filteredUsers = studentUsers.where((u) {
                      final att = attendanceMap[u.uid];

                      // Search filter
                      final matchesSearch = _searchQuery.isEmpty ||
                          u.name.toLowerCase().contains(_searchQuery) ||
                          u.studentId.toLowerCase().contains(_searchQuery) ||
                          u.department.toLowerCase().contains(_searchQuery);

                      if (!matchesSearch) return false;

                      // Status filter
                      if (_selectedFilter == 'checked_in') {
                        return att != null && att.isCheckedIn;
                      } else if (_selectedFilter == 'checked_out') {
                        return att != null && att.isCheckedOut;
                      } else if (_selectedFilter == 'absent') {
                        return att == null || (!att.isCheckedIn && !att.isCheckedOut);
                      }

                      return true;
                    }).toList();

                    if (filteredUsers.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_search_rounded, size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            const Text(
                              'Tidak ada data siswa ditemukan',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Coba ganti filter atau kata kunci pencarian Anda',
                              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
                        final attendance = attendanceMap[user.uid];

                        return _buildUserAttendanceCard(user, attendance);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) setState(() => _selectedFilter = key);
      },
      selectedColor: const Color(0xFF1E3A8A),
      backgroundColor: const Color(0xFFF1F5F9),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : const Color(0xFF475569),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
    );
  }

  Widget _buildUserAttendanceCard(UserModel user, AttendanceModel? attendance) {
    final bool isCheckedIn = attendance?.isCheckedIn ?? false;
    final bool isCheckedOut = attendance?.isCheckedOut ?? false;

    Color badgeColor = const Color(0xFF94A3B8);
    String statusText = 'Belum Presensi';
    IconData statusIcon = Icons.access_time_rounded;

    if (isCheckedIn) {
      badgeColor = const Color(0xFF10B981);
      statusText = 'Sedang Masuk';
      statusIcon = Icons.sensors_rounded;
    } else if (isCheckedOut) {
      badgeColor = const Color(0xFF2563EB);
      statusText = 'Sudah Pulang';
      statusIcon = Icons.check_circle_outline_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${user.studentId} • ${user.department}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (attendance != null) ...[
            const Divider(height: 20),
            Row(
              children: [
                _buildInfoBadge('Jam Masuk', attendance.formattedCheckIn, const Color(0xFF10B981)),
                const SizedBox(width: 14),
                _buildInfoBadge('Jam Pulang', attendance.formattedCheckOut, const Color(0xFF2563EB)),
                const SizedBox(width: 14),
                _buildInfoBadge('Total Waktu', attendance.formattedDuration, const Color(0xFF8B5CF6)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    attendance.workModeLabel,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoBadge(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}
