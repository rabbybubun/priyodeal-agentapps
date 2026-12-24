import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:priyodeal_partner/screens/super_admin_structure_screen.dart';

void main() {
  test('phase 1 covers dashboard/user/merchant/product/order', () {
    expect(superAdminPhases.length, 6);
    final phase1 = superAdminPhases.first.modules.map((m) => m.$1).join(' ');
    for (final k in ['Dashboard', 'User', 'Merchant', 'Product', 'Order']) {
      expect(phase1, contains(k));
    }
    final statuses = superAdminPhases
        .expand((p) => p.modules)
        .map((m) => m.$2)
        .toSet();
    expect(statuses, {'done', 'partial', 'planned'});
  });

  testWidgets('structure screen renders phases', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SuperAdminStructureScreen()),
    );
    expect(find.textContaining('Super Admin Structure'), findsWidgets);
    expect(find.textContaining('Phase 1'), findsWidgets);
  });
}
