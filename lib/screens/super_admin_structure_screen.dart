import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'admin_sync_screen.dart';

/// Super Admin structure from Rabby's PriyoDeal admin-panel document.
/// Status reflects what exists in the PHP admin (priyodeal-admin) today:
/// done = working on live MySQL tables, partial = scaffold / needs
/// migration or new data source, planned = later phase.
class SuperAdminPhase {
  final String title;
  final List<(String, String)> modules; // (name, status)
  const SuperAdminPhase(this.title, this.modules);
}

const superAdminPhases = <SuperAdminPhase>[
  SuperAdminPhase('Phase 1 — Dashboard, User, Merchant, Product, Order', [
    ('Dashboard KPI (গ্রাহক/মার্চেন্ট/পণ্য/অর্ডার/বিক্রি/খরচ/লাভ)', 'done'),
    ('আজকের অর্ডার, পেমেন্ট পেন্ডিং, রিফান্ড পেন্ডিং', 'done'),
    ('নতুন মার্চেন্ট আবেদন, নতুন গ্রাহক, ৩০ দিনের বিক্রি গ্রাফ', 'done'),
    ('User Management (সব ইউজার, কাস্টমার, মার্চেন্ট, এজেন্ট)', 'done'),
    ('Active / Blocked / Pending ইউজার, Approve-Block', 'done'),
    ('User Profile, Activity Log', 'done'),
    ('KYC Verification, Login History, Password Reset', 'partial'),
    ('Merchant Approval, Shop/Category, Suspension', 'done'),
    ('Merchant Products/Orders/Balance/Due/Reports', 'done'),
    ('Merchant Commission, Merchant Payment/Settlement', 'partial'),
    ('Product: All/Add/Edit/Delete, Category, Brand, Barcode', 'done'),
    ('Stock, Low Stock, Out of Stock, Best Selling', 'done'),
    ('Featured Products, Variations, Reviews, Offers/Discount', 'partial'),
    ('Order: All/Pending/Confirmed/Delivered/Cancelled', 'done'),
    ('Order Invoice, Return/Refund Orders', 'done'),
    ('Processing/Ready/Shipped, Exchange, Tracking', 'partial'),
  ]),
  SuperAdminPhase('Phase 2 — Booking, Property, Tour & Travel', [
    ('All Bookings (Doctor/Hotel/Tour/Vehicle/Property/Event)', 'partial'),
    ('Property: Landlord/Tenant/Listing/Rent/Approval', 'planned'),
    ('Tour: Packages/Seats/Hotel/Guide/Ticket', 'planned'),
  ]),
  SuperAdminPhase('Phase 3 — Payment, Delivery, Referral', [
    ('Payment Methods (bKash/Nagad/Rocket/Bank/COD)', 'partial'),
    ('Transaction History, Refund, Withdrawal, Settlement', 'partial'),
    ('Delivery Partner/Assignment/Zones/Tracking', 'partial'),
    ('Referral Level 1/2/3, Commission Setup', 'partial'),
    ('Referral Withdrawal, Fraud Detection', 'planned'),
  ]),
  SuperAdminPhase('Phase 4 — Accounting, VAT, Tax, Reports', [
    ('Cash Book, Income/Expense, Accounts', 'done'),
    ('General Ledger, Journal, Voucher, Bank Book', 'partial'),
    ('Profit & Loss, Balance Sheet, Cash Flow', 'partial'),
    ('VAT/Tax/TDS/VDS, Financial Reports', 'planned'),
  ]),
  SuperAdminPhase('Phase 5 — Marketing, Support, Employee', [
    ('Banner/Slider/Coupon/Flash Sale', 'partial'),
    ('Push/SMS/Email Campaign', 'planned'),
    ('Support Tickets, Complaints, Dispute, FAQ', 'partial'),
    ('Employee/Department/Role/Permission/Branch', 'partial'),
    ('Attendance, Salary', 'planned'),
  ]),
  SuperAdminPhase('Phase 6 — Security, API, Automation, Analytics', [
    ('Admin Login Security, CSRF, Activity/Audit Log', 'done'),
    ('API Management (Agent API live)', 'done'),
    ('Two-Factor, IP Management, Backup/Restore', 'planned'),
    ('Analytics, Automation, Multi-Level Approval', 'planned'),
  ]),
];

class SuperAdminStructureScreen extends StatelessWidget {
  const SuperAdminStructureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    var done = 0, partial = 0, planned = 0;
    for (final p in superAdminPhases) {
      for (final m in p.modules) {
        if (m.$2 == 'done') {
          done++;
        } else if (m.$2 == 'partial') {
          partial++;
        } else {
          planned++;
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Super Admin Structure')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF052668), Color(0xFF0057FF)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'PRIYODEAL ADMIN • Phase 1–6\nDone $done • Partial $partial • Planned $planned',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sync_rounded),
              title: const Text('Admin Live Sync',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text(
                  'Banner, Coupon, FAQ, Property, Tour, Booking, Referral — admin theke live'),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const AdminSyncScreen())),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ওয়েব অ্যাডমিন: priyodeal.smrabby.com → Super Admin মেনু। '
            'Partial = টেবিল/মাইগ্রেশন তৈরি, পূর্ণ ফ্লো পরের ধাপে।',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          for (final phase in superAdminPhases) ...[
            const SizedBox(height: 18),
            Text(
              phase.title,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
            ),
            const SizedBox(height: 8),
            for (final m in phase.modules)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    m.$2 == 'done'
                        ? Icons.check_circle_rounded
                        : m.$2 == 'partial'
                        ? Icons.timelapse_rounded
                        : Icons.schedule_rounded,
                    color: m.$2 == 'done'
                        ? PartnerTheme.primaryEmerald
                        : m.$2 == 'partial'
                        ? PartnerTheme.warningAmber
                        : muted,
                    size: 20,
                  ),
                  title: Text(m.$1, style: const TextStyle(fontSize: 13)),
                  trailing: Text(
                    m.$2.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: muted,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
