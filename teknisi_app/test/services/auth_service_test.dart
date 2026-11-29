import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teknisi_app/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restores the saved technician session after app restart', () async {
    SharedPreferences.setMockInitialValues({
      'session.user_id': 17,
      'session.nama': 'Teknisi SafeEdu',
      'session.email': 'teknisi@example.com',
      'session.role': 'teknisi',
      'session.bidang': 'lapangan',
    });

    await AuthService.instance.restoreSession();

    expect(AuthService.instance.isLoggedIn, isTrue);
    expect(AuthService.instance.userId, 17);
    expect(AuthService.instance.nama, 'Teknisi SafeEdu');
    expect(AuthService.instance.bidang, 'lapangan');
  });
}
