import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  int? userId;
  String? nama;
  String? email;
  String? role;
  String? bidang;
  bool isOnDuty = true;

  bool get isLoggedIn => userId != null;

  Future<void> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    userId = preferences.getInt('session.user_id');
    nama = preferences.getString('session.nama');
    email = preferences.getString('session.email');
    role = preferences.getString('session.role');
    bidang = preferences.getString('session.bidang');
  }

  Future<void> _saveSession() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('session.user_id', userId!);
    await preferences.setString('session.nama', nama ?? '');
    await preferences.setString('session.email', email ?? '');
    await preferences.setString('session.role', role ?? '');
    await preferences.setString('session.bidang', bidang ?? '');
  }

  /// Panggil POST /api/auth/login dengan role 'teknisi'
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'email': email.trim(),
          'password': password,
          'role': 'teknisi',
        }),
      );

      final data = json.decode(res.body);

      if (res.statusCode != 200 || data['success'] != true) {
        return data['message'] ?? 'Email atau password teknisi salah.';
      }

      final user = data['data'];
      userId = user['id'];
      nama = user['nama'];
      this.email = user['email'];
      role = user['role'];
      bidang = user['bidang'];
      await _saveSession();
      return null;
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';
    }
  }

  /// Memperbarui data profil terbaru dari backend
  Future<void> reloadProfile() async {
    if (userId == null) return;
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/me?user_id=$userId'),
        headers: {'Accept': 'application/json'},
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true) {
          final user = data['data'];
          nama = user['nama'] ?? nama;
          email = user['email'] ?? email;
          role = user['role'] ?? role;
          bidang = user['bidang'] ?? bidang;
          await _saveSession();
        }
      }
    } catch (_) {}
  }

  /// Memperbarui profil teknisi ke backend (nama dan kata sandi opsional)
  Future<String?> updateProfile({
    required String nama,
    String? currentPassword,
    String? newPassword,
  }) async {
    if (userId == null) {
      return 'Sesi login tidak valid. Silakan login kembali.';
    }

    try {
      final body = <String, dynamic>{
        'user_id': userId,
        'nama': nama.trim(),
      };
      if (currentPassword != null && currentPassword.isNotEmpty) {
        body['current_password'] = currentPassword;
      }
      if (newPassword != null && newPassword.isNotEmpty) {
        body['password'] = newPassword;
      }

      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(body),
      );

      final data = json.decode(res.body);

      if (res.statusCode != 200 || data['success'] != true) {
        if (data['errors'] != null && data['errors'] is Map) {
          final firstError = (data['errors'] as Map).values.first;
          if (firstError is List && firstError.isNotEmpty) {
            return firstError.first.toString();
          }
          return firstError.toString();
        }
        return data['message'] ?? 'Gagal memperbarui profil.';
      }

      final user = data['data'];
      this.nama = user['nama'] ?? this.nama;
      this.email = user['email'] ?? this.email;
      this.role = user['role'] ?? this.role;
      this.bidang = user['bidang'] ?? this.bidang;
      await _saveSession();
      return null;
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';
    }
  }

  Future<void> logout() async {
    if (userId != null) {
      try {
        http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/auth/logout'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'user_id': userId}),
        );
      } catch (_) {}
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('session.user_id');
    await preferences.remove('session.nama');
    await preferences.remove('session.email');
    await preferences.remove('session.role');
    await preferences.remove('session.bidang');
    userId = null;
    nama = null;
    email = null;
    role = null;
    bidang = null;
  }
}
