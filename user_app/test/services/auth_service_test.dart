import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restores the saved user session after app restart', () async {
    SharedPreferences.setMockInitialValues({
      'session.user_id': 42,
      'session.nama': 'Siswa SafeEdu',
      'session.email': 'siswa@example.com',
      'session.role': 'siswa',
    });

    await AuthService.instance.restoreSession();

    expect(AuthService.instance.isLoggedIn, isTrue);
    expect(AuthService.instance.userId, 42);
    expect(AuthService.instance.nama, 'Siswa SafeEdu');
    expect(AuthService.instance.email, 'siswa@example.com');
    expect(AuthService.instance.role, 'siswa');
  });
}
