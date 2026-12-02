# Zoho Attendance App (Enterprise Edition)

Aplikasi presensi dan kehadiran modern terinspirasi oleh antarmuka dan alur kerja **Zoho People / Zoho Attendance**, dibangun menggunakan **Flutter** dan terhubung penuh ke **Firebase** (Firebase Authentication & Cloud Firestore).

---

## 🚀 Fitur Utama

### 1. Desain & Antarmuka Zoho People
- Desain korporat elegan dengan palet warna resmi Zoho (Deep Navy Blue `#1E3A8A`, Royal Blue `#2563EB`, Emerald Green `#10B981`).
- Jam digital interaktif (*real-time ticker clock*) yang diperbarui setiap detik.
- Kartu punch kehadiran dinamis dengan live status:
  - 🟠 Belum Check-In
  - 🟢 Sedang Aktif Bekerja (dengan penghitung durasi real-time)
  - 🔵 Presensi Selesai / Sudah Check-Out (dengan total jam kerja)
- Mode kerja fleksibel:
  - 🏢 Di Kantor / Sekolah
  - 🏠 Remote / Work From Home (WFH)
  - 🚗 Tugas Lapangan / Dinas Luar
- Catatan agenda kerja harian saat presensi.

---

### 2. Multi-Role (Siswa / Karyawan & Guru / Administrator)

#### A. Portal Siswa / Karyawan (`/views/student/`)
- **Student Dashboard (`student_dashboard.dart`)**:
  - Greeting cerdas & tanggal real-time.
  - Widget terminal punch Zoho untuk Check-In & Check-Out cepat.
  - Kartu statistik kehadiran hari ini (Jam Masuk, Jam Pulang, Durasi, Mode Kerja).
  - Menu peluncur layanan presensi.
  - Bottom Navigation Bar 4 tab: Beranda, Presensi, Riwayat, Profil.
- **Presensi Harian (`attendance_view.dart`)**:
  - Jam digital layar penuh dengan status badge.
  - Pilihan mode kerja (Kantor, Remote, Lapangan).
  - Input catatan aktivitas kerja.
  - Tombol aksi Check-In dan Check-Out dengan dialog konfirmasi.
  - Kartu informasi kebijakan shift & batas toleransi keterlambatan (08:30 WIB).
- **Riwayat & Pengajuan Cuti (`history_view.dart`)**:
  - **Tab 1 - Riwayat Presensi**: Ringkasan total hari, hadir tepat waktu, terlambat, dan total jam kerja. Daftar kartu presensi lengkap dengan status badge.
  - **Tab 2 - Pengajuan Cuti/Izin**: Formulir pengajuan izin (Sakit, Cuti Tahunan, Izin Pribadi, Tugas Luar) beserta rentang tanggal dan alasan. Melihat status persetujuan (*Menunggu*, *Disetujui*, *Ditolak*) dan catatan admin.
- **Profil Pengguna (`profile_view.dart`)**:
  - Avatar inisial, nama lengkap, ID / NIM / NIP, email, dan departemen/kelas.
  - Ringkasan statistik kehadiran keseluruhan.
  - Tombol logout dengan konfirmasi aman.

#### B. Portal Guru / Administrator (`/views/admin/`)
- **Admin Dashboard (`teacher.dashboard.dart`)**:
  - Statistik real-time: Total Siswa/Karyawan, Hadir Hari Ini, Sedang Aktif Bekerja, Terlambat, Belum Hadir.
  - Pusat kendali navigasi cepat.
  - Bagian persetujuan cuti & izin pending: Setujui (*Approve*) atau Tolak (*Reject*) langsung dengan catatan admin.
  - Live feed aktivitas presensi hari ini secara real-time.
- **Live Monitoring Kehadiran (`monitoring_view.dart`)**:
  - Papan status kehadiran real-time mirip Zoho "Who's In".
  - Pencarian berdasarkan nama, NIM/NIP, atau kelas.
  - Filter chip: *Semua*, *Sedang Masuk (Active)*, *Sudah Pulang*, *Belum Presensi*.
  - Menampilkan jam masuk, jam pulang, durasi aktif, dan mode kerja masing-masing individu.
- **Manajemen Siswa & Staf (`student_management.dart`)**:
  - Direktori seluruh pengguna terdaftar.
  - Tambah pengguna baru melalui formulir dialog.
  - Ubah peran akun (*Siswa/Karyawan* ⇄ *Guru/Admin*).
  - Hapus data pengguna dari sistem.
- **Laporan & Rekap Kehadiran (`report_view.dart`)**:
  - Filter periode: *Hari Ini*, *7 Hari Terakhir*, *Bulan Ini*, atau *Rentang Tanggal Kustom*.
  - Indikator persentase ketepatan waktu & bilah kemajuan (*progress bar* visual).
  - Statistik rata-rata jam kerja per hari.
  - Tabel rekapitulasi data kehadiran dengan tombol simulasi ekspor laporan.

---

### 3. Autentikasi & Firebase Backend (`/views/auth/`, `/services/`, `/models/`)
- **Auth Gate (`main.dart`)**: Otomatis mendeteksi sesi login via `FirebaseAuth.authStateChanges()`. Jika login berhasil, sistem mengambil dokumen pengguna dari Firestore dan otomatis mengarahkan ke dashboard yang sesuai peran (*Role-based routing*).
- **Halaman Login (`login_view.dart`)**: Desain elegan dengan validasi email/password, toggle visibilitas kata sandi, checkbox ingat perangkat, dan fitur reset kata sandi via email.
- **Halaman Registrasi (`register_view.dart`)**: Pemilihan peran (Siswa vs Guru), ID/NIM/NIP, Departemen/Kelas, No. HP, Email, dan validasi kata sandi.
- **Firestore Service (`firestore_service.dart`)**:
  - Koleksi `users`: Data profil dan peran pengguna.
  - Koleksi `attendances`: Catatan presensi berbasis ID unik `${userId}_${yyyy-MM-dd}`.
  - Koleksi `leave_requests`: Pengajuan cuti dan perizinan.

---

## 📂 Struktur File Proyek

```
lib/
├── firebase_options.dart          # Konfigurasi platform Firebase
├── main.dart                      # Entry point, Auth Gate & Zoho Theme
├── models/
│   ├── attendance_model.dart      # Model AttendanceModel & LeaveRequestModel
│   └── user_model.dart            # Model UserModel (Siswa & Guru)
├── services/
│   ├── auth_service.dart          # Layanan Firebase Auth & Session
│   └── firestore_service.dart     # Layanan Cloud Firestore CRUD & Streams
└── views/
    ├── register_view.dart         # Registrasi akun baru
    ├── auth/
    │   └── login_view.dart        # Login Zoho Attendance
    ├── student/
    │   ├── student_dashboard.dart # Dashboard Siswa / Karyawan (Bottom Nav)
    │   ├── attendance_view.dart   # Terminal Punch In / Out Harian
    │   ├── history_view.dart      # Riwayat & Permohonan Cuti
    │   └── profile_view.dart      # Profil & Pengaturan Akun
    └── admin/
        ├── teacher.dashboard.dart # Dashboard Admin / Guru
        ├── monitoring_view.dart   # Live Who's In Monitoring
        ├── student_management.dart# Manajemen Siswa & Peran
        └── report_view.dart       # Laporan & Analitik Kehadiran
```

---

## 📲 Cara Menjalankan Aplikasi

1. Buka terminal pada folder proyek:
   ```bash
   cd flutter_application_1
   ```

2. Jalankan dependensi:
   ```bash
   flutter pub get
   ```

3. Jalankan aplikasi pada emulator atau perangkat fisik (Android / iOS / Web / macOS):
   ```bash
   flutter run
   ```

4. Buat akun baru pada halaman **Daftar Sekarang**:
   - Pilih peran **Siswa / Karyawan** untuk mencoba alur check-in dan pengajuan cuti.
   - Buat akun kedua dengan peran **Guru / Admin** untuk memantau kehadiran siswa secara real-time dan menyetujui izin/cuti.
