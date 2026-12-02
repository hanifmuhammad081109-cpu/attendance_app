import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Google Sign-In instance with web client ID configured for token issuance
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '104062169974-0e50jl6h3hg3osrtbmvan1ks54t8qfd3.apps.googleusercontent.com',
  );

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current Firebase User
  User? get currentUser => _auth.currentUser;

  // Get current user profile data from Firestore
  Future<UserModel?> getCurrentUserData() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, user.uid);
      } else {
        // Fallback: If user doc does not exist yet, create a default one
        final defaultUser = UserModel(
          uid: user.uid,
          name: user.displayName ?? (user.email?.split('@').first ?? 'Pengguna'),
          email: user.email ?? '',
          role: 'student',
          studentId: 'ID-${user.uid.substring(0, 6).toUpperCase()}',
          department: 'Umum',
          avatarUrl: user.photoURL,
          createdAt: DateTime.now(),
        );
        await _firestore.collection('users').doc(user.uid).set(defaultUser.toMap());
        return defaultUser;
      }
    } catch (e) {
      return null;
    }
  }

  // Stream of UserModel for reactive UI updates
  Stream<UserModel?> streamCurrentUserData() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(null);
      }
      return _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) {
          return null;
        }
        return UserModel.fromMap(snapshot.data()!, user.uid);
      });
    });
  }

  // Sign In with Email & Password
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = credential.user!.uid;
      final doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, uid);
      } else {
        // Create user document if it was missing
        final newUser = UserModel(
          uid: uid,
          name: credential.user!.displayName ?? email.split('@').first,
          email: email.trim(),
          role: 'student',
          studentId: 'ID-${uid.substring(0, 6).toUpperCase()}',
          department: 'Umum',
          createdAt: DateTime.now(),
        );
        await _firestore.collection('users').doc(uid).set(newUser.toMap());
        return newUser;
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Terjadi kesalahan saat masuk: $e';
    }
  }

  // Sign Up with Email, Password & Profile Data
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
    required String role, // 'student' or 'admin'
    required String studentId,
    required String department,
    String? phoneNumber,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = credential.user!.uid;
      await credential.user!.updateDisplayName(name.trim());

      final userModel = UserModel(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        role: role.trim(),
        studentId: studentId.trim(),
        department: department.trim(),
        phoneNumber: phoneNumber?.trim(),
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(uid).set(userModel.toMap());
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Gagal mendaftar akun: $e';
    }
  }

  // Sign In or Register with Google Account
  Future<UserModel?> signInWithGoogle({
    String? preferredRole,
    String? studentId,
    String? department,
    String? phoneNumber,
  }) async {
    try {
      // Trigger Google account selector modal
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      // If user closed or cancelled the modal
      if (googleUser == null) {
        return null;
      }

      // Obtain auth tokens from Google
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create Firebase credential using the tokens
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Authenticate with Firebase Auth
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        throw 'Gagal mendapatkan data akun dari Google.';
      }

      final uid = firebaseUser.uid;
      final docRef = _firestore.collection('users').doc(uid);
      final doc = await docRef.get();

      if (doc.exists && doc.data() != null) {
        // Existing user returning to the app
        return UserModel.fromMap(doc.data()!, uid);
      } else {
        // First-time user: automatically register and save to Firestore
        final String displayName = (firebaseUser.displayName != null && firebaseUser.displayName!.trim().isNotEmpty)
            ? firebaseUser.displayName!.trim()
            : (googleUser.displayName ?? (firebaseUser.email?.split('@').first ?? 'Pengguna'));

        final String finalRole = (preferredRole != null && preferredRole.trim().isNotEmpty)
            ? preferredRole.trim()
            : 'student';

        final String finalStudentId = (studentId != null && studentId.trim().isNotEmpty)
            ? studentId.trim()
            : 'ID-${uid.substring(0, 6).toUpperCase()}';

        final String finalDepartment = (department != null && department.trim().isNotEmpty)
            ? department.trim()
            : 'Umum';

        final newUser = UserModel(
          uid: uid,
          name: displayName,
          email: firebaseUser.email ?? googleUser.email,
          role: finalRole,
          studentId: finalStudentId,
          department: finalDepartment,
          phoneNumber: (phoneNumber != null && phoneNumber.trim().isNotEmpty)
              ? phoneNumber.trim()
              : firebaseUser.phoneNumber,
          avatarUrl: firebaseUser.photoURL ?? googleUser.photoUrl,
          createdAt: DateTime.now(),
        );

        await docRef.set(newUser.toMap());
        return newUser;
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } on PlatformException catch (e) {
      throw _handlePlatformException(e);
    } catch (e) {
      final str = e.toString();
      if (str.contains('10') || str.contains('ApiException')) {
        throw 'Autentikasi Google gagal (Kode 10 / DEVELOPER_ERROR). Pastikan SHA-1 sidik jari aplikasi sudah didaftarkan di Firebase Console dan Google Sign-In aktif.';
      }
      throw 'Gagal masuk dengan Google: $e';
    }
  }

  // Send Password Reset
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Gagal mengirim email reset: $e';
    }
  }

  // Sign Out from both Firebase and Google
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  // Error handling mapper for Firebase Auth
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun dengan email ini tidak ditemukan.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah. Silakan coba lagi.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan gunakan akun lain atau login.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode masuk lain. Silakan login menggunakan metode sebelumnya.';
      case 'operation-not-allowed':
        return 'Penyedia login Google belum diaktifkan di Firebase Console. Buka Firebase -> Authentication -> Sign-in method -> aktifkan Google.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Minimal 6 karakter.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan tunggu beberapa saat.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }

  // Error handling for PlatformException (Google Sign-In specific)
  String _handlePlatformException(PlatformException e) {
    if (e.code == 'sign_in_canceled') {
      return 'Masuk dengan Google dibatalkan.';
    }
    if (e.code == 'network_error') {
      return 'Koneksi internet bermasalah saat menghubungkan ke Google.';
    }
    if (e.message != null && (e.message!.contains('10') || e.message!.contains('ApiException'))) {
      return 'Autentikasi Google gagal (Kode 10 / DEVELOPER_ERROR). Pastikan SHA-1 aplikasi sudah didaftarkan di Firebase Console.';
    }
    return e.message ?? 'Terjadi kesalahan sistem (${e.code}).';
  }
}
