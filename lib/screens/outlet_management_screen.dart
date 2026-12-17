import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/finance_service.dart';
import '../theme/app_theme.dart';

/// Full-page Branch & Outlet Management screen accessible from Profile Tab.
/// Allows switching active outlet, adding a new branch/outlet, and renaming existing ones.
class OutletManagementScreen extends StatefulWidget {
  const OutletManagementScreen({super.key});

  @override
  State<OutletManagementScreen> createState() => _OutletManagementScreenState();
}

class _OutletManagementScreenState extends State<OutletManagementScreen> {
  Future<void> _addOrEditOutlet({int? editIndex}) async {
    final isEdit = editIndex != null;
    final existing = isEdit ? PartnerFinanceService.outlets[editIndex] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isEdit ? 'শাখার তথ্য এডিট করুন' : 'নতুন শাখা / আউটলেট যোগ করুন',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'শাখা / দোকানের নাম *',
                hintText: 'যেমন: ভাই ভাই স্টোর (উত্তরা শাখা)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: InputDecoration(
                labelText: 'ঠিকানা / লোকেশন',
                hintText: 'যেমন: উত্তরা সেক্টর-১০, ঢাকা',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(isEdit ? 'আপডেট' : 'যুক্ত করুন'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) return;
    final newName = nameCtrl.text.trim();
    final newLoc = locCtrl.text.trim().isEmpty ? 'ঢাকা' : locCtrl.text.trim();

    setState(() {
      if (isEdit && existing != null) {
        final wasActive = PartnerFinanceService.activeOutletName == existing.name;
        PartnerFinanceService.outlets[editIndex] = ShopOutlet(
          id: existing.id,
          name: newName,
          location: newLoc,
          salesTotal: existing.salesTotal,
        );
        if (wasActive) PartnerFinanceService.activeOutletName = newName;
      } else {
        PartnerFinanceService.outlets.add(
          ShopOutlet(
            id: 'out_${DateTime.now().millisecondsSinceEpoch}',
            name: newName,
            location: newLoc,
            salesTotal: 0,
          ),
        );
        PartnerFinanceService.activeOutletName = newName;
      }
    });
    await PartnerFinanceService.save();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).cardTheme.color ?? Colors.white;
    final borderCol = isDark ? const Color(0xFF23304A) : const Color(0xFFE6EBF4);
    final mutedCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final outlets = PartnerFinanceService.outlets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('শাখা ও আউটলেট', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
      ),
      body: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
        itemCount: outlets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final outlet = outlets[i];
          final active = outlet.name == PartnerFinanceService.activeOutletName;
          return Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: active ? PartnerTheme.primaryBlue : borderCol,
                width: active ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () async {
                setState(() => PartnerFinanceService.activeOutletName = outlet.name);
                await PartnerFinanceService.save();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('সক্রিয় শাখা পরিবর্তন হয়েছে: ${outlet.name}'),
                      backgroundColor: PartnerTheme.primaryEmerald,
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: (active ? PartnerTheme.primaryBlue : mutedCol)
                          .withValues(alpha: 0.14),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: active ? PartnerTheme.primaryBlue : mutedCol,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            outlet.name,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            outlet.location,
                            style: TextStyle(fontSize: 11, color: mutedCol),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            active ? 'বর্তমানে চালু আছে' : 'চালু করতে ট্যাপ করুন',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: active ? PartnerTheme.primaryEmerald : mutedCol,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'এডিট',
                      icon: const Icon(Icons.edit_outlined, size: 19, color: PartnerTheme.primaryBlue),
                      onPressed: () => _addOrEditOutlet(editIndex: i),
                    ),
                    if (active)
                      const Icon(Icons.check_circle_rounded, color: PartnerTheme.primaryBlue, size: 22),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditOutlet(),
        backgroundColor: const Color(0xFF0A3D7A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('নতুন শাখা যোগ করুন', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}
