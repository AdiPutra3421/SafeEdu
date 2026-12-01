import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:user_app/main.dart';
import 'package:user_app/screens/auth/register_screen.dart';

void main() {
  testWidgets('Login screen renders for unauthenticated user', (tester) async {
    await tester.pumpWidget(const SafeEduUserApp());

    expect(find.text('SafeEdu'), findsOneWidget);
    expect(find.text('Masuk sebagai Siswa'), findsOneWidget);
    expect(find.text('Email Sekolah'), findsOneWidget);
    expect(find.text('Daftar di sini'), findsOneWidget);

    await tester.pump();
  });

  testWidgets('Registration screen keeps the existing three-field form',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RegisterScreen()),
    );

    expect(find.text('Daftar Akun Siswa'), findsOneWidget);
    expect(find.text('Langkah 1 dari 1'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text('Buat Akun'), findsOneWidget);
    expect(find.text('Masuk di sini'), findsOneWidget);
  });
}
