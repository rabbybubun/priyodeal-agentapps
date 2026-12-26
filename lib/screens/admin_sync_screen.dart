import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Live sync with PriyoDeal Super Admin (priyodeal.smrabby.com).
/// Admin-e ja add/change hobe ekhane dekhabe; booking/support APK theke
/// pathale admin-e jabe. Ek-i MySQL database.
class AdminSyncScreen extends StatefulWidget {
  const AdminSyncScreen({super.key});
  @override
  State<AdminSyncScreen> createState() => _AdminSyncScreenState();
}

class _AdminSyncScreenState extends State<AdminSyncScreen> {
  static const _sections = <(String, String, bool)>[
    ('Banners', 'banners', false),
    ('Coupons', 'coupons', false),
    ('FAQs', 'faqs', false),
    ('Pages / Policy', 'pages', false),
    ('Properties', 'properties', false),
    ('Tour Packages', 'tour-packages', false),
    ('My Bookings', 'bookings', true),
    ('My Referrals', 'referrals/me', true),
    ('My Commissions', 'commissions/me', true),
    ('Support Tickets', 'support', true),
    ('Reviews', 'reviews', true),
  ];
  final Map<String, List<dynamic>> _data = {};
  final Map<String, String> _errors = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    for (final s in _sections) {
      try {
        final r = await ApiService.get(s.$2, auth: s.$3);
        final items = (r is Map && r['items'] is List)
            ? r['items'] as List
            : (r is List ? r : const []);
        _data[s.$2] = items;
        _errors.remove(s.$2);
      } catch (e) {
        _data[s.$2] = const [];
        _errors[s.$2] = 'Load hoyni (login lagte pare)';
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  String _title(dynamic it) {
    if (it is Map) {
      for (final k in ['title', 'name', 'code', 'question', 'subject', 'service_type', 'slug']) {
        final v = it[k];
        if (v != null && '$v'.isNotEmpty) return '$v';
      }
      return '#${it['id'] ?? ''}';
    }
    return '$it';
  }

  String _sub(dynamic it) {
    if (it is Map) {
      final parts = <String>[];
      for (final k in ['status', 'price', 'rent', 'discount', 'amount', 'created_at']) {
        if (it[k] != null && '${it[k]}'.isNotEmpty) parts.add('$k: ${it[k]}');
      }
      return parts.join(' • ');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Live Sync'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
                children: [
                  for (final s in _sections) ...[
                    const SizedBox(height: 16),
                    Text('${s.$1} (${_data[s.$2]?.length ?? 0})',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14)),
                    const SizedBox(height: 6),
                    if (_errors[s.$2] != null)
                      Text(_errors[s.$2]!,
                          style: const TextStyle(
                              color: Colors.redAccent, fontSize: 12))
                    else if ((_data[s.$2] ?? const []).isEmpty)
                      const Text('Admin-e ekhono kichu add hoyni',
                          style: TextStyle(color: Colors.grey, fontSize: 12))
                    else
                      for (final it in _data[s.$2]!)
                        Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            title: Text(_title(it),
                                style: const TextStyle(fontSize: 13)),
                            subtitle: _sub(it).isEmpty
                                ? null
                                : Text(_sub(it),
                                    style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                  ],
                ],
              ),
            ),
    );
  }
}
