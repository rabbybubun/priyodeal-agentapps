import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App language for auth screens. English is default, Bangla second.
enum AppLanguage { en, bn }

/// Persisted language choice, shared by auth + profile logout.
final ValueNotifier<AppLanguage> authLanguageNotifier =
    ValueNotifier<AppLanguage>(AppLanguage.en);

enum AuthError {
  accountNotFound,
  wrongPassword,
  duplicateEmail,
  duplicatePhone,
  identityMismatch,
}

class AuthAccount {
  const AuthAccount({
    required this.name,
    required this.phone,
    required this.email,
    required this.password,
  });

  final String name;
  final String phone;
  final String email;
  final String password;

  Map<String, String> toJson() => {
    'name': name,
    'phone': phone,
    'email': email,
    'password': password,
  };

  factory AuthAccount.fromJson(Map<String, dynamic> json) => AuthAccount(
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    password: json['password'] as String? ?? '',
  );

  AuthAccount copyWith({String? password}) => AuthAccount(
    name: name,
    phone: phone,
    email: email,
    password: password ?? this.password,
  );
}

/// Local/mock auth stored in SharedPreferences (no backend yet).
/// Replace the storage calls with a real API when one is available;
/// never treat this as secure credential storage in production.
class AuthService {
  static const _accountsKey = 'priyodeal_accounts_v1';
  static const _sessionEmailKey = 'priyodeal_session_email_v1';
  static const _languageKey = 'priyodeal_auth_language_v1';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  static Future<void> initLanguage() async {
    final prefs = await _prefs;
    authLanguageNotifier.value = prefs.getString(_languageKey) == 'bn'
        ? AppLanguage.bn
        : AppLanguage.en;
  }

  static Future<void> setLanguage(AppLanguage language) async {
    authLanguageNotifier.value = language;
    final prefs = await _prefs;
    await prefs.setString(_languageKey, language.name);
  }

  static String normalizePhone(String phone) {
    var value = phone.replaceAll(RegExp(r'[\s-]'), '');
    if (value.startsWith('+880')) value = '0${value.substring(4)}';
    if (value.startsWith('880')) value = '0${value.substring(3)}';
    return value;
  }

  static Future<List<AuthAccount>> _accounts() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => AuthAccount.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveAccounts(List<AuthAccount> accounts) async {
    final prefs = await _prefs;
    await prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
  }

  static Future<AuthAccount?> currentAccount() async {
    final prefs = await _prefs;
    final email = prefs.getString(_sessionEmailKey);
    if (email == null || email.isEmpty) return null;
    for (final account in await _accounts()) {
      if (account.email == email) return account;
    }
    return null;
  }

  static Future<AuthError?> register({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    final accounts = await _accounts();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = normalizePhone(phone);
    if (accounts.any((a) => a.email == cleanEmail)) {
      return AuthError.duplicateEmail;
    }
    if (accounts.any((a) => a.phone == cleanPhone)) {
      return AuthError.duplicatePhone;
    }
    accounts.add(
      AuthAccount(
        name: name.trim(),
        phone: cleanPhone,
        email: cleanEmail,
        password: password,
      ),
    );
    await _saveAccounts(accounts);
    final prefs = await _prefs;
    await prefs.setString(_sessionEmailKey, cleanEmail);
    return null;
  }

  /// [identifier] may be the account email or mobile number.
  static Future<AuthError?> login({
    required String identifier,
    required String password,
  }) async {
    final accounts = await _accounts();
    final id = identifier.trim().toLowerCase();
    final phone = normalizePhone(identifier);
    AuthAccount? match;
    for (final account in accounts) {
      if (account.email == id || account.phone == phone) {
        match = account;
        break;
      }
    }
    if (match == null) return AuthError.accountNotFound;
    if (match.password != password) return AuthError.wrongPassword;
    final prefs = await _prefs;
    await prefs.setString(_sessionEmailKey, match.email);
    return null;
  }

  /// Local reset: the email AND mobile number must match one account.
  static Future<AuthError?> resetPassword({
    required String email,
    required String phone,
    required String newPassword,
  }) async {
    final accounts = await _accounts();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = normalizePhone(phone);
    final index = accounts.indexWhere(
      (a) => a.email == cleanEmail && a.phone == cleanPhone,
    );
    if (index < 0) return AuthError.identityMismatch;
    accounts[index] = accounts[index].copyWith(password: newPassword);
    await _saveAccounts(accounts);
    return null;
  }

  static Future<void> logout() async {
    final prefs = await _prefs;
    await prefs.remove(_sessionEmailKey);
  }
}

/// All auth-screen copy in English and Bangla.
class AuthStrings {
  const AuthStrings(this.language);
  final AppLanguage language;
  bool get bn => language == AppLanguage.bn;

  String get tagline =>
      bn ? 'আপনার দোকানের হিসাব, এক অ্যাপেই' : 'Your shop accounts, in one app';
  String get loginTitle => bn ? 'লগইন' : 'Login';
  String get loginSubtitle =>
      bn ? 'পার্টনার অ্যাকাউন্টে লগইন করুন' : 'Log in to your partner account';
  String get registerTitle => bn ? 'রেজিস্টার' : 'Register';
  String get registerSubtitle =>
      bn ? 'নতুন পার্টনার অ্যাকাউন্ট খুলুন' : 'Create a new partner account';
  String get forgetTitle => bn ? 'পাসওয়ার্ড ভুলে গেছেন?' : 'Forget password?';
  String get forgetSubtitle => bn
      ? 'ইমেইল ও মোবাইল নম্বর যাচাই করে নতুন পাসওয়ার্ড দিন'
      : 'Verify your email and mobile number, then set a new password';
  String get fullName => bn ? 'পুরো নাম' : 'Full name';
  String get mobile => bn ? 'মোবাইল নম্বর' : 'Mobile number';
  String get email => bn ? 'ইমেইল' : 'Email';
  String get emailOrMobile =>
      bn ? 'ইমেইল বা মোবাইল নম্বর' : 'Email or mobile number';
  String get password => bn ? 'পাসওয়ার্ড' : 'Password';
  String get confirmPassword => bn ? 'পাসওয়ার্ড আবার দিন' : 'Confirm password';
  String get newPassword => bn ? 'নতুন পাসওয়ার্ড' : 'New password';
  String get confirmNewPassword =>
      bn ? 'নতুন পাসওয়ার্ড আবার দিন' : 'Confirm new password';
  String get loginButton => bn ? 'লগইন করুন' : 'Log in';
  String get registerButton => bn ? 'অ্যাকাউন্ট খুলুন' : 'Create account';
  String get resetButton => bn ? 'পাসওয়ার্ড রিসেট করুন' : 'Reset password';
  String get forgetLink => bn ? 'পাসওয়ার্ড ভুলে গেছেন?' : 'Forget password?';
  String get noAccount =>
      bn ? 'অ্যাকাউন্ট নেই? রেজিস্টার করুন' : 'No account? Register';
  String get haveAccount =>
      bn ? 'অ্যাকাউন্ট আছে? লগইন করুন' : 'Already have an account? Log in';
  String get backToLogin => bn ? 'লগইনে ফিরে যান' : 'Back to login';
  String get logout => bn ? 'লগআউট' : 'Logout';
  String get logoutConfirmTitle => bn ? 'লগআউট করবেন?' : 'Log out?';
  String get logoutConfirmBody => bn
      ? 'আবার ঢুকতে লগইন করতে হবে।'
      : 'You will need to log in again to continue.';
  String get cancel => bn ? 'বাতিল' : 'Cancel';
  String get resetDone => bn
      ? 'পাসওয়ার্ড রিসেট হয়েছে। এখন লগইন করুন।'
      : 'Password reset done. Please log in.';
  String get welcomeBack => bn ? 'স্বাগতম!' : 'Welcome back!';

  // Validation
  String get nameRequired => bn
      ? 'নাম দিন (কমপক্ষে ৩ অক্ষর)'
      : 'Enter your name (at least 3 characters)';
  String get phoneInvalid =>
      bn ? 'সঠিক মোবাইল নম্বর দিন' : 'Enter a valid mobile number';
  String get emailRequired => bn ? 'ইমেইল দিন' : 'Enter your email';
  String get emailInvalid => bn ? 'সঠিক ইমেইল দিন' : 'Enter a valid email';
  String get identifierRequired =>
      bn ? 'ইমেইল বা মোবাইল নম্বর দিন' : 'Enter your email or mobile number';
  String get passwordRequired => bn ? 'পাসওয়ার্ড দিন' : 'Enter your password';
  String get passwordShort => bn
      ? 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে'
      : 'Password must be at least 6 characters';
  String get passwordMismatch =>
      bn ? 'পাসওয়ার্ড মেলেনি' : 'Passwords do not match';

  String error(AuthError error) => switch (error) {
    AuthError.accountNotFound =>
      bn
          ? 'অ্যাকাউন্ট পাওয়া যায়নি। আগে রেজিস্টার করুন।'
          : 'Account not found. Please register first.',
    AuthError.wrongPassword =>
      bn
          ? 'পাসওয়ার্ড ভুল হয়েছে। আবার চেষ্টা করুন।'
          : 'Wrong password. Try again.',
    AuthError.duplicateEmail =>
      bn
          ? 'এই ইমেইল দিয়ে অ্যাকাউন্ট ইতিমধ্যে আছে। লগইন করুন।'
          : 'An account with this email already exists. Please log in.',
    AuthError.duplicatePhone =>
      bn
          ? 'এই মোবাইল নম্বর দিয়ে অ্যাকাউন্ট ইতিমধ্যে আছে। লগইন করুন।'
          : 'An account with this mobile number already exists. Please log in.',
    AuthError.identityMismatch =>
      bn
          ? 'ইমেইল ও মোবাইল নম্বর মেলেনি। যাচাই করে আবার দিন।'
          : 'Email and mobile number do not match an account.',
  };
}
