import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class AttendanceView extends StatefulWidget {
  final UserModel? currentUser;

  const AttendanceView({super.key, this.currentUser});

  @override
  State<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<AttendanceView> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  final _notesController = TextEditingController();

  UserModel? _user;
  Timer? _clockTimer;
  DateTime _currentTime = DateTime.now();
  String _selectedWorkMode = 'office'; // 'office', 'remote', 'field'
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _user = widget.currentUser;
    if (_user == null) {
      _loadUser();
    }
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  Future<void> _loadUser() async {
    final u = await _authService.getCurrentUserData();
    if (mounted) setState(() => _user = u);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleCheckIn() async {
    if (_user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Check-In'),
        content: Text(
          'Lakukan presensi masuk sekarang pada pukul ${DateFormat('HH:mm:ss').format(_currentTime)} WIB?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Check-In'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _firestoreService.checkIn(
        user: _user!,
        workMode: _selectedWorkMode,
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        location: _selectedWorkMode == 'office' ? 'Kampus Utama / Kantor Pusat' : (_selectedWorkMode == 'remote' ? 'Work From Home' : 'Tugas Luar Kantor'),
      );

      _notesController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi Check-In berhasil dicatat!'),
          backgroundColor: Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCheckOut(AttendanceModel attendance) async {
    if (_user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Check-Out'),
        content: Text(
          'Lakukan presensi pulang sekarang pada pukul ${DateFormat('HH:mm:ss').format(_currentTime)} WIB?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Check-Out'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _firestoreService.checkOut(_user!.uid);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi Check-Out berhasil dicatat. Selamat beristirahat!'),
          backgroundColor: Color(0xFF2563EB),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1E3A8A))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Presensi Harian', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0.5,
      ),
      body: StreamBuilder<AttendanceModel?>(
        stream: _firestoreService.streamTodayAttendance(_user!.uid),
        builder: (context, snapshot) {
          final todayAttendance = snapshot.data;
          final bool isCheckedIn = todayAttendance?.isCheckedIn ?? false;
          final bool isCheckedOut = todayAttendance?.isCheckedOut ?? false;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clock & Punch Terminal Card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E3A8A).withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Live Clock
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('EEEE, d MMMM yyyy').format(_currentTime),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          DateFormat('HH:mm:ss').format(_currentTime),
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.0,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Waktu Indonesia Barat (WIB)',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 24),

                        // Status Badge
                        _buildStatusPill(isCheckedIn, isCheckedOut, todayAttendance),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Today Summary Pills
                  if (todayAttendance != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildSummaryItem(
                              icon: Icons.login_rounded,
                              iconColor: const Color(0xFF10B981),
                              title: 'Check-In',
                              value: todayAttendance.formattedCheckIn,
                              subtitle: todayAttendance.statusLabel,
                            ),
                          ),
                          Container(height: 40, width: 1, color: const Color(0xFFE2E8F0)),
                          Expanded(
                            child: _buildSummaryItem(
                              icon: Icons.logout_rounded,
                              iconColor: const Color(0xFF2563EB),
                              title: 'Check-Out',
                              value: todayAttendance.formattedCheckOut,
                              subtitle: isCheckedOut ? 'Selesai' : 'Belum Pulang',
                            ),
                          ),
                          Container(height: 40, width: 1, color: const Color(0xFFE2E8F0)),
                          Expanded(
                            child: _buildSummaryItem(
                              icon: Icons.timer_outlined,
                              iconColor: const Color(0xFF8B5CF6),
                              title: 'Durasi',
                              value: todayAttendance.formattedDuration,
                              subtitle: 'Jam Kerja',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Form Presensi: Work Mode & Notes (Only visible before check-in)
                  if (!isCheckedIn && !isCheckedOut) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Lokasi & Mode Kerja',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildModeChoice('office', '🏢 Di Kantor', Icons.business_rounded),
                              const SizedBox(width: 8),
                              _buildModeChoice('remote', '🏠 WFH / Remote', Icons.home_work_rounded),
                              const SizedBox(width: 8),
                              _buildModeChoice('field', '🚗 Lapangan', Icons.directions_car_rounded),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Catatan Aktivitas / Rencana Kerja (Opsional)',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _notesController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: 'Tulis tugas atau agenda kerja Anda hari ini...',
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Action Button
                  if (!isCheckedIn && !isCheckedOut)
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _handleCheckIn,
                      icon: const Icon(Icons.touch_app_rounded, size: 22),
                      label: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'CHECK-IN SEKARANG',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    )
                  else if (isCheckedIn)
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : () => _handleCheckOut(todayAttendance!),
                      icon: const Icon(Icons.logout_rounded, size: 22),
                      label: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'CHECK-OUT SEKARANG',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB)),
                          SizedBox(width: 10),
                          Text(
                            'Presensi Kehadiran Hari Ini Selesai',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 28),

                  // Shift & Policy Card (Zoho style)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 20, color: Color(0xFF2563EB)),
                            SizedBox(width: 8),
                            Text(
                              'Kebijakan & Jadwal Shift Standar',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        _buildPolicyRow('Shift Kerja Standar', '08:00 - 17:00 WIB (8 Jam)'),
                        const SizedBox(height: 8),
                        _buildPolicyRow('Batas Toleransi Keterlambatan', 'Maksimal 08:30 WIB'),
                        const SizedBox(height: 8),
                        _buildPolicyRow('Jam Istirahat', '12:00 - 13:00 WIB'),
                        const SizedBox(height: 8),
                        _buildPolicyRow('Status Karyawan / Siswa', '${_user!.name} (${_user!.studentId})'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusPill(bool isCheckedIn, bool isCheckedOut, AttendanceModel? attendance) {
    String label = 'Belum Melakukan Check-In Hari Ini';
    Color bgColor = Colors.white.withValues(alpha: 0.2);
    Color textColor = Colors.white;

    if (isCheckedIn) {
      label = 'Sedang Aktif Bekerja / Masuk Sejak ${attendance?.formattedCheckIn}';
      bgColor = const Color(0xFF10B981);
    } else if (isCheckedOut) {
      label = 'Sudah Selesai Check-Out (${attendance?.formattedDuration})';
      bgColor = const Color(0xFF3B82F6);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Column(
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
        const SizedBox(height: 2),
        Text(subtitle, style: TextStyle(fontSize: 10, color: iconColor, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildModeChoice(String mode, String label, IconData icon) {
    final isSelected = _selectedWorkMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedWorkMode = mode),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
            border: Border.all(
              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
              width: isSelected ? 1.8 : 1,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF64748B)),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPolicyRow(String key, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(key, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
      ],
    );
  }
}
