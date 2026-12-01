import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teknisi_app/screens/auth/login_screen.dart';

void main() {
  testWidgets('Technician login screen displays branded login form',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );

    expect(find.text('SafeEdu Teknisi'), findsOneWidget);
    expect(find.text('Masuk ke Akun Teknisi'), findsOneWidget);
    expect(find.text('Email Dinas'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
  });
}
