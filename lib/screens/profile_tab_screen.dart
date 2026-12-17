import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../services/auth_service.dart';
import '../services/finance_service.dart';
import 'auth_screens.dart';
import '../theme/app_theme.dart';
import 'category_management_screen.dart';
import 'invoice_settings_screen.dart';
import 'outlet_management_screen.dart';
import 'staff_roles_screen.dart';

class ProfileTabScreen extends StatefulWidget {
  final VoidCallback onSwitchOutlet;
  final VoidCallback onOpenQr;
  final VoidCallback onOpenStaffRoles;
  final VoidCallback onOpenAllModules;
  final VoidCallback onOpenNotes;
  final VoidCallback onOpenCashClose;

  const ProfileTabScreen({
    super.key,
    required this.onSwitchOutlet,
    required this.onOpenQr,
    required this.onOpenStaffRoles,
    required this.onOpenAllModules,
    required this.onOpenNotes,
    required this.onOpenCashClose,
  });

  @override
  State<ProfileTabScreen> createState() => _ProfileTabScreenState();
}

class _ProfileTabScreenState extends State<ProfileTabScreen> {
  static const String _ownerPhotoPrefKey = 'owner_profile_photo_v1';
  String? _ownerPhotoPath;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_ownerPhotoPrefKey);
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() => _ownerPhotoPath = saved);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(source: source, imageQuality: 80, maxWidth: 800);
      if (picked != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_ownerPhotoPrefKey, picked.path);
        if (mounted) setState(() => _ownerPhotoPath = picked.path);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ছবি নেওয়া যায়নি')));
      }
    }
  }

  void _showPhotoSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('প্রোফাইল ছবি আপডেট করুন', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _pickPhoto(ImageSource.camera);
                    },
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('ছবি তুলুন'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _pickPhoto(ImageSource.gallery);
                    },
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('গ্যালারি'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Brand Shop Profile Card with Updatable Owner Photo
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _showPhotoSheet,
                    child: Stack(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE6EBF4)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _ownerPhotoPath != null
                              ? Image.file(
                                  File(_ownerPhotoPath!),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Image.asset('assets/images/app_logo.png', fit: BoxFit.contain),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Image.asset('assets/images/app_logo.png', fit: BoxFit.contain),
                                ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: PartnerTheme.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(PartnerFinanceService.activeOutletName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        const Text('মশিউর রহমান • Owner', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: PartnerTheme.primaryEmerald.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('PriyoDeal Partner ERP (সম্পূর্ণ ফ্রি)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: PartnerTheme.primaryEmerald)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(isDark ? Icons.nightlight_round : Icons.wb_sunny_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('ডার্ক থিম মোড', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: Text(isDark ? 'বর্তমানে ডার্ক থিম চালু' : 'বর্তমানে ক্লিন লাইট থিম চালু', style: const TextStyle(fontSize: 11)),
                  value: isDark,
                  onChanged: (v) => themeNotifier.value = v ? ThemeMode.dark : ThemeMode.light,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('শাখা ও আউটলেট পরিবর্তন', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: Text(PartnerFinanceService.activeOutletName, style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const OutletManagementScreen()),
                    );
                    if (mounted) setState(() {});
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('ক্যাটাগরি ম্যানেজমেন্ট (আয় ও ব্যয়)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('আয় ও ব্যয়ের ক্যাটাগরি চালু, বন্ধ ও নতুন যুক্ত', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('ইনভয়েস ও ভাউচার সেটিংস', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('ক্রয় ও বিক্রয়ের ভাউচার অটো কাস্টমাইজ করুন', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const InvoiceSettingsScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.qr_code_2_rounded, color: PartnerTheme.primaryBlue),
                  title: const Text('প্রিয়ডিল পেমেন্ট QR স্ট্যান্ডি', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('দোকানের কাউন্টারে প্রিন্ট ও পেমেন্ট গ্রহণ', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenQr,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('কর্মচারী ও রোল অ্যাক্সেস (ERP)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Owner, Manager, Salesman, Store Keeper', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const StaffRolesScreen()),
                    );
                    if (mounted) setState(() {});
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calculate_outlined, color: PartnerTheme.primaryBlue),
                  title: const Text('ক্যাশ মিলাই (দৈনিক ক্লোজিং)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('হাতের ক্যাশ ও মালিকের উত্তোলন সমন্বয়', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenCashClose,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.checklist_rounded, color: PartnerTheme.primaryBlue),
                  title: const Text('ব্যবসার নোট ও রিমাইন্ডার', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('বাজারের তালিকা ও কাজের রিমাইন্ডার', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenNotes,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.apps_rounded, color: PartnerTheme.primaryBlue),
                  title: const Text('সব ERP মডিউল (১৮+ ফিচার)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('শাখা ট্রান্সফার, ভ্যাট ও অন্যান্য টুলস', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenAllModules,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ValueListenableBuilder<AppLanguage>(
              valueListenable: authLanguageNotifier,
              builder: (context, language, _) {
                final s = AuthStrings(language);
                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.language_rounded, color: PartnerTheme.primaryBlue),
                      title: Text(language == AppLanguage.bn ? 'ভাষা / Language' : 'Language / ভাষা', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      trailing: const LanguageSwitcher(),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: PartnerTheme.dangerRose),
                      title: Text(s.logout, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: PartnerTheme.dangerRose)),
                      onTap: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(s.logoutConfirmTitle),
                            content: Text(s.logoutConfirmBody),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
                              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.logout)),
                            ],
                          ),
                        );
                        if (confirmed != true || !context.mounted) return;
                        await AuthService.logout();
                        if (!context.mounted) return;
                        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (_) => false,
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: PartnerTheme.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.android_rounded, color: PartnerTheme.primaryBlue, size: 20),
                  ),
                  title: const Text('Md. Moshiur Rahman', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  subtitle: const Text('Android Developer', style: TextStyle(fontSize: 11)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: PartnerTheme.primaryEmerald.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.language_rounded, color: PartnerTheme.primaryEmerald, size: 20),
                  ),
                  title: const Text('Rabby Islam', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  subtitle: const Text('Web Developer • PriyoDeal Partner ERP v1.0.0', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
