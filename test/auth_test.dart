import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:priyodeal_partner/screens/auth_screens.dart';
import 'package:priyodeal_partner/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    authLanguageNotifier.value = AppLanguage.en;
  });

  test(
    'register, duplicate check, login, wrong password, reset, logout',
    () async {
      expect(
        await AuthService.register(
          name: 'Rabby Islam',
          phone: '+8801712345678',
          email: 'Rabby@Example.com',
          password: 'secret1',
        ),
        isNull,
      );
      expect((await AuthService.currentAccount())?.email, 'rabby@example.com');

      expect(
        await AuthService.register(
          name: 'Other',
          phone: '01812345678',
          email: 'rabby@example.com',
          password: 'secret1',
        ),
        AuthError.duplicateEmail,
      );
      expect(
        await AuthService.register(
          name: 'Other',
          phone: '01712345678',
          email: 'other@example.com',
          password: 'secret1',
        ),
        AuthError.duplicatePhone,
      );

      await AuthService.logout();
      expect(await AuthService.currentAccount(), isNull);
      expect(
        await AuthService.login(
          identifier: '01712345678',
          password: 'wrong-pass',
        ),
        AuthError.wrongPassword,
      );
      expect(
        await AuthService.login(
          identifier: 'nobody@example.com',
          password: 'secret1',
        ),
        AuthError.accountNotFound,
      );
      expect(
        await AuthService.login(
          identifier: 'rabby@example.com',
          password: 'secret1',
        ),
        isNull,
      );

      expect(
        await AuthService.resetPassword(
          email: 'rabby@example.com',
          phone: '01912345678',
          newPassword: 'newpass1',
        ),
        AuthError.identityMismatch,
      );
      expect(
        await AuthService.resetPassword(
          email: 'rabby@example.com',
          phone: '01712345678',
          newPassword: 'newpass1',
        ),
        isNull,
      );
      await AuthService.logout();
      expect(
        await AuthService.login(
          identifier: '01712345678',
          password: 'newpass1',
        ),
        isNull,
      );
    },
  );

  test('language choice persists', () async {
    await AuthService.setLanguage(AppLanguage.bn);
    authLanguageNotifier.value = AppLanguage.en;
    await AuthService.initLanguage();
    expect(authLanguageNotifier.value, AppLanguage.bn);
  });

  testWidgets('login EN, switch to BN, register + forget screens bilingual', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsWidgets);
    expect(find.text('Email or mobile number'), findsOneWidget);
    expect(find.text('Forget password?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lang-bn')));
    await tester.pumpAndSettle();
    expect(find.text('লগইন'), findsWidgets);
    expect(find.text('ইমেইল বা মোবাইল নম্বর'), findsOneWidget);
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsOneWidget);

    // Empty submit shows Bangla validation.
    await tester.ensureVisible(find.text('লগইন করুন'));
    await tester.tap(find.text('লগইন করুন'));
    await tester.pumpAndSettle();
    expect(find.text('ইমেইল বা মোবাইল নম্বর দিন'), findsOneWidget);

    await tester.ensureVisible(find.text('অ্যাকাউন্ট নেই? রেজিস্টার করুন'));
    await tester.tap(find.text('অ্যাকাউন্ট নেই? রেজিস্টার করুন'));
    await tester.pumpAndSettle();
    expect(find.text('রেজিস্টার'), findsWidgets);
    expect(find.text('পুরো নাম'), findsOneWidget);
    expect(find.text('পাসওয়ার্ড আবার দিন'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lang-en')));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Forget password?'));
    await tester.tap(find.text('Forget password?'));
    await tester.pumpAndSettle();
    expect(find.text('New password'), findsOneWidget);
    expect(find.text('Reset password'), findsOneWidget);
  });

  testWidgets('auth gate shows login when logged out', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthGate()));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
