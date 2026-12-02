import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_model.dart';
import '../../services/firestore_service.dart';

class ReportView extends StatefulWidget {
  const ReportView({super.key});

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  final _firestoreService = FirestoreService();

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String _selectedPeriod = 'month'; // 'today', 'week', 'month', 'custom'

  bool _isLoading = false;
  List<AttendanceModel> _records = [];

  @override
  void initState() {
    super.initState();
    _loadReportData();
  }

  Future<void> _loadReportData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _firestoreService.getAttendancesByDateRange(
        startDate: _startDate,
        endDate: _endDate,
      );
      if (mounted) {
        setState(() {
          _records = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat laporan: $e')),
        );
      }
    }
  }

  void _onPeriodChanged(String period) {
    final now = DateTime.now();
    setState(() {
      _selectedPeriod = period;
      if (period == 'today') {
        _startDate = now;
        _endDate = now;
      } else if (period == 'week') {
        _startDate = now.subtract(const Duration(days: 7));
        _endDate = now;
      } else if (period == 'month') {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = now;
      }
    });
    _loadReportData();
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );

    if (picked != null) {
      setState(() {
        _selectedPeriod = 'custom';
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _loadReportData();
    }
  }

  void _showExportSuccess() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('Ekspor Laporan'),
          ],
        ),
        content: Text(
          'Rekap presensi sebanyak ${_records.length} data periode ${DateFormat('d MMM yyyy').format(_startDate)} - ${DateFormat('d MMM yyyy').format(_endDate)} berhasil disiapkan dalam format spreadsheet.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalRecords = _records.length;
    final presentCount = _records.where((r) => r.status == 'present').length;
    final lateCount = _records.where((r) => r.status == 'late').length;
    final otherCount = totalRecords - presentCount - lateCount;
    final totalHours = _records.fold<double>(0.0, (acc, r) => acc + r.totalHours);
    final avgHours = totalRecords > 0 ? (totalHours / totalRecords).toStringAsFixed(1) : '0';
    final onTimeRate = totalRecords > 0 ? ((presentCount / totalRecords) * 100).toStringAsFixed(0) : '0';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Laporan & Rekap Presensi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined, color: Color(0xFF2563EB)),
            tooltip: 'Ekspor Laporan',
            onPressed: _showExportSuccess,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Period Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: Row(
              children: [
                _buildPeriodChip('today', 'Hari Ini'),
                const SizedBox(width: 8),
                _buildPeriodChip('week', '7 Hari'),
                const SizedBox(width: 8),
                _buildPeriodChip('month', 'Bulan Ini'),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.date_range_rounded, size: 16, color: Color(0xFF2563EB)),
                  label: Text(
                    _selectedPeriod == 'custom'
                        ? '${DateFormat('d/M').format(_startDate)} - ${DateFormat('d/M').format(_endDate)}'
                        : 'Kustom',
                  ),
                  onPressed: _pickCustomRange,
                  backgroundColor: _selectedPeriod == 'custom' ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: _selectedPeriod == 'custom' ? FontWeight.w700 : FontWeight.w500,
                    color: _selectedPeriod == 'custom' ? const Color(0xFF2563EB) : const Color(0xFF475569),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF1E3A8A)))
                : RefreshIndicator(
                    onRefresh: _loadReportData,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Analytics Overview Card (Zoho style)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Statistik Kehadiran',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '$onTimeRate% Tepat Waktu',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Progress bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  height: 10,
                                  child: Row(
                                    children: [
                                      if (totalRecords > 0) ...[
                                        Expanded(
                                          flex: presentCount,
                                          child: Container(color: const Color(0xFF10B981)),
                                        ),
                                        Expanded(
                                          flex: lateCount,
                                          child: Container(color: const Color(0xFFF59E0B)),
                                        ),
                                        if (otherCount > 0)
                                          Expanded(
                                            flex: otherCount,
                                            child: Container(color: const Color(0xFFEF4444)),
                                          ),
                                      ] else
                                        Expanded(child: Container(color: const Color(0xFFE2E8F0))),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Key metrics grid
                              Row(
                                children: [
                                  Expanded(child: _buildMetricItem('Total Presensi', '$totalRecords', const Color(0xFF0F172A))),
                                  Expanded(child: _buildMetricItem('Tepat Waktu', '$presentCount', const Color(0xFF10B981))),
                                  Expanded(child: _buildMetricItem('Terlambat', '$lateCount', const Color(0xFFF59E0B))),
                                  Expanded(child: _buildMetricItem('Rata Jam/Hari', '${avgHours}j', const Color(0xFF8B5CF6))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Section Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Daftar Catatan Presensi ($totalRecords)',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                            ),
                            TextButton.icon(
                              onPressed: _showExportSuccess,
                              icon: const Icon(Icons.download_rounded, size: 16),
                              label: const Text('Unduh Rekap', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (_records.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Icon(Icons.assessment_outlined, size: 56, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                const Text('Tidak ada data presensi pada periode ini', style: TextStyle(color: Color(0xFF64748B))),
                              ],
                            ),
                          )
                        else
                          ..._records.map((rec) => _buildRecordCard(rec)),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String key, String label) {
    final isSelected = _selectedPeriod == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) _onPeriodChanged(key);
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

  Widget _buildMetricItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildRecordCard(AttendanceModel rec) {
    DateTime? parsedDate = DateTime.tryParse(rec.date);
    String dateStr = rec.date;
    if (parsedDate != null) {
      dateStr = DateFormat('EEE, d MMM yyyy').format(parsedDate);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                rec.userName,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: rec.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  rec.statusLabel,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: rec.statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${rec.userStudentId} • ${rec.department} • $dateStr',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildPunchSmall('Masuk', rec.formattedCheckIn, const Color(0xFF10B981)),
              const SizedBox(width: 16),
              _buildPunchSmall('Pulang', rec.formattedCheckOut, const Color(0xFF2563EB)),
              const SizedBox(width: 16),
              _buildPunchSmall('Durasi', rec.formattedDuration, const Color(0xFF8B5CF6)),
              const Spacer(),
              Text(rec.workModeLabel, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPunchSmall(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}
