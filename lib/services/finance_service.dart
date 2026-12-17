import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class CatalogProductTemplate {
  final String name;
  final String category;
  final String unit;
  final double buyPrice;
  final double sellPrice;
  final String imageAsset;
  final List<String> keywords;

  const CatalogProductTemplate({
    required this.name,
    required this.category,
    required this.unit,
    required this.buyPrice,
    required this.sellPrice,
    required this.imageAsset,
    this.keywords = const [],
  });
}

class PartnerFinanceService {
  static String activeOutletName = 'ভাই ভাই স্টোর (মিরপুর)';
  static double baseMonthlyIncome = 108400.0;
  static double baseMonthlySales = 143350.0;
  static double baseMonthlyExpenses = 93200.0;

  static List<ShopOutlet> outlets = [
    ShopOutlet(id: 'out_1', name: 'ভাই ভাই স্টোর (মিরপুর)', location: 'মিরপুর-১০, ঢাকা', salesTotal: 92400),
    ShopOutlet(id: 'out_2', name: 'শাখা ২ - উত্তরা', location: 'সেক্টর-৭, উত্তরা', salesTotal: 52800),
    ShopOutlet(id: 'out_all', name: 'সব আউটলেট (একত্রে)', location: 'কেন্দ্রীয় হিসাব', salesTotal: 145200),
  ];

  static List<LedgerTransaction> transactions = [];
  static List<BusinessProduct> products = [];
  static List<BusinessParty> parties = [];
  static List<PaymentAccount> accounts = [];
  static List<BusinessSaleInvoice> invoices = [];
  static List<BusinessNote> notes = [];
  static List<OnlineOrder> orders = [];
  static List<QuotationRecord> quotations = [];
  static List<String> categories = [
    'তেল ও ঘি',
    'চাল ও ডাল',
    'নিত্যপণ্য',
    'ইলেকট্রনিক্স',
    'পানীয় ও স্ন্যাক্স',
  ];

  static final List<StaffMember> staffMembers = [
    StaffMember(id: 'st_1', name: 'মশিউর রহমান', role: 'Owner', permissionsSummary: 'সব শাখা ও পূর্ণ নিয়ন্ত্রণ'),
    StaffMember(id: 'st_2', name: 'কামরুল হাসান', role: 'Salesman', permissionsSummary: 'বিক্রয় POS ও বাকি দেখা'),
    StaffMember(id: 'st_3', name: 'ফরিদ আহমেদ', role: 'Store Keeper', permissionsSummary: 'স্টক, গুদাম ও শাখা ট্রান্সফার'),
    StaffMember(id: 'st_4', name: 'সাদিয়া ইসলাম', role: 'Accountant', permissionsSummary: 'আর্থিক রিপোর্ট, ক্যাশ বই ও ভ্যাট'),
  ];

  static const String _kTxKey = 'partner_transactions_v2';
  static const String _kProdKey = 'partner_products_v2';
  static const String _kPartyKey = 'partner_parties_v2';
  static const String _kAccKey = 'partner_accounts_v2';
  static const String _kInvKey = 'partner_invoices_v2';
  static const String _kNoteKey = 'partner_notes_v2';
  static const String _kCatKey = 'partner_categories_v1';

  static Future<void> init() async {
    _ensureDefaultsLoaded();
    try {
      final prefs = await SharedPreferences.getInstance();

      final accStr = prefs.getString(_kAccKey);
      if (accStr != null) {
        final List list = jsonDecode(accStr);
        final parsed = list.map((i) => PaymentAccount.fromJson(i)).toList();
        if (parsed.isNotEmpty) accounts = parsed;
      }

      final prodStr = prefs.getString(_kProdKey);
      if (prodStr != null) {
        final List list = jsonDecode(prodStr);
        final parsed = list.map((i) {
          final p = BusinessProduct.fromJson(i);
          if (p.imageAsset == null || p.imageAsset!.isEmpty) {
            return BusinessProduct(
              id: p.id,
              name: p.name,
              sku: p.sku,
              category: p.category,
              unit: p.unit,
              stock: p.stock,
              branch2Stock: p.branch2Stock,
              buyPrice: p.buyPrice,
              sellPrice: p.sellPrice,
              warranty: p.warranty,
              isActive: p.isActive,
              minAlertStock: p.minAlertStock,
              imageAsset: defaultImageForProduct(p.name, p.category),
            );
          }
          return p;
        }).toList();
        if (parsed.isNotEmpty) products = parsed;
      }

      final catStr = prefs.getString(_kCatKey);
      if (catStr != null) {
        final List list = jsonDecode(catStr);
        final parsedCats = list.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
        if (parsedCats.isNotEmpty) categories = parsedCats;
      }

      final partyStr = prefs.getString(_kPartyKey);
      if (partyStr != null) {
        final List list = jsonDecode(partyStr);
        final parsed = list.map((i) => BusinessParty.fromJson(i)).toList();
        if (parsed.isNotEmpty) parties = parsed;
      }

      final txStr = prefs.getString(_kTxKey);
      if (txStr != null) {
        final List list = jsonDecode(txStr);
        final parsed = list.map((i) => LedgerTransaction.fromJson(i)).toList();
        if (parsed.isNotEmpty) transactions = parsed;
      }

      if (prefs.getBool('seeded_multi_account_tx_v1') != true) {
        if (!transactions.any((t) => t.accountType == 'bank' || t.accountType == 'mfs')) {
          transactions.addAll(_defaultMultiAccountSeedTransactions());
          transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          await prefs.setString(_kTxKey, jsonEncode(transactions.map((t) => t.toJson()).toList()));
        }
        await prefs.setBool('seeded_multi_account_tx_v1', true);
      }

      if (prefs.getBool('seeded_party_tx_v1') != true) {
        if (!transactions.any((t) => t.partyId != null)) {
          transactions.addAll(_defaultPartySeedTransactions());
          transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          await prefs.setString(_kTxKey, jsonEncode(transactions.map((t) => t.toJson()).toList()));
        }
        await prefs.setBool('seeded_party_tx_v1', true);
      }

      final invStr = prefs.getString(_kInvKey);
      if (invStr != null) {
        final List list = jsonDecode(invStr);
        invoices = list.map((i) => BusinessSaleInvoice.fromJson(i)).toList();
      }

      final noteStr = prefs.getString(_kNoteKey);
      if (noteStr != null) {
        final List list = jsonDecode(noteStr);
        final parsed = list.map((i) => BusinessNote.fromJson(i)).toList();
        if (parsed.isNotEmpty) notes = parsed;
      }
    } catch (_) {
      _ensureDefaultsLoaded();
    }
  }

  static void _ensureDefaultsLoaded() {
    if (accounts.isEmpty) {
      accounts = [
        PaymentAccount(id: 'cash_1', name: 'হাতে আছে (ক্যাশ)', type: 'cash', balance: 12450.0),
        PaymentAccount(id: 'bank_1', name: 'ডাচ-বাংলা ব্যাংক', type: 'bank', provider: 'DBBL', balance: 28220.0),
        PaymentAccount(id: 'mfs_1', name: 'বিকাশ ও নগদ মার্চেন্ট', type: 'mfs', provider: 'bKash', balance: 15000.0),
      ];
    }
    if (products.isEmpty) {
      products = [
        BusinessProduct(
          id: 'p1',
          name: 'রূপচাঁদা সয়াবিন তেল (১ লিটার)',
          sku: 'OIL-101',
          category: 'তেল ও ঘি',
          unit: 'লিটার',
          stock: 14,
          branch2Stock: 12,
          buyPrice: 172,
          sellPrice: 185,
          minAlertStock: 5,
          imageAsset: 'assets/images/products/prod_oil.png',
        ),
        BusinessProduct(
          id: 'p2',
          name: 'মিনিকেট প্রিমিয়াম চাল (২৫ কেজি)',
          sku: 'RICE-25',
          category: 'চাল ও ডাল',
          unit: 'বস্তা',
          stock: 22,
          branch2Stock: 10,
          buyPrice: 1650,
          sellPrice: 1800,
          minAlertStock: 5,
          imageAsset: 'assets/images/products/prod_rice.jpg',
        ),
        BusinessProduct(
          id: 'p3',
          name: 'তীর চিনি (১ কেজি প্যাকেট)',
          sku: 'SUG-01',
          category: 'নিত্যপণ্য',
          unit: 'কেজি',
          stock: 45,
          branch2Stock: 15,
          buyPrice: 130,
          sellPrice: 140,
          minAlertStock: 10,
          imageAsset: 'assets/images/products/prod_sugar.png',
        ),
        BusinessProduct(
          id: 'p4',
          name: 'ভিশন রাইস কুকার (২.৮ লি.)',
          sku: 'ELC-88',
          category: 'ইলেকট্রনিক্স',
          unit: 'পিস',
          stock: 3,
          branch2Stock: 3,
          buyPrice: 2650,
          sellPrice: 3100,
          warranty: '১ বছর অফিশিয়াল ওয়ারেন্টি',
          minAlertStock: 4,
          imageAsset: 'assets/images/products/prod_cooker.png',
        ),
        BusinessProduct(
          id: 'p5',
          name: 'ফ্রেশ ডিম (১ হালি)',
          sku: 'EGG-04',
          category: 'নিত্যপণ্য',
          unit: 'হালি',
          stock: 30,
          branch2Stock: 12,
          buyPrice: 46,
          sellPrice: 52,
          minAlertStock: 8,
          imageAsset: 'assets/images/products/prod_eggs.jpg',
        ),
        BusinessProduct(
          id: 'p6',
          name: 'ডানো গুঁড়া দুধ (৫০০ গ্রাম)',
          sku: 'MLK-50',
          category: 'নিত্যপণ্য',
          unit: 'প্যাকেট',
          stock: 0,
          branch2Stock: 5,
          buyPrice: 410,
          sellPrice: 445,
          minAlertStock: 4,
          imageAsset: 'assets/images/products/prod_milk.png',
        ),
      ];
    }
    if (parties.isEmpty) {
      parties = [
        BusinessParty(id: 'cust_1', type: 'customer', name: 'আবুল কাশেম (দর্জি)', phone: '01711223344', dueBalance: 2350),
        BusinessParty(id: 'cust_2', type: 'customer', name: 'আনোয়ার সাহেব (মাস্টার)', phone: '01822334455', dueBalance: 1200),
        BusinessParty(id: 'cust_3', type: 'customer', name: 'জহিরুল ইসলাম', phone: '01633445566', dueBalance: 850),
        BusinessParty(id: 'supp_1', type: 'supplier', name: 'সিটি মিলস হোলসেল ডিলার', phone: '01944556677', dueBalance: -15000),
      ];
    }
    if (transactions.isEmpty) {
      transactions = [
        LedgerTransaction(
          id: 'tx_1',
          customerName: 'আবুল কাশেম (নগদ বিক্রয়)',
          amount: 1850,
          type: TransactionType.cashIn,
          note: 'মিনিকেট চাল ১ বস্তা',
          accountType: 'cash',
          timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
        ),
        LedgerTransaction(
          id: 'tx_2',
          customerName: 'ডিলার মালামাল ক্রয়',
          amount: 5200,
          type: TransactionType.dueOut,
          note: 'সয়াবিন তেল কার্টুন',
          accountType: 'cash',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        ..._defaultMultiAccountSeedTransactions(),
        ..._defaultPartySeedTransactions(),
      ];
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    }
    if (notes.isEmpty) {
      notes = [
        BusinessNote(id: 'n1', text: 'রূপচাঁদা তেল ৫ কার্টুন অর্ডার দিতে হবে', isDone: false),
        BusinessNote(id: 'n2', text: 'উত্তরা শাখায় চিনি পাঠানো হয়েছে চেক করা', isDone: true),
      ];
    }
    if (orders.isEmpty) {
      orders = [
        OnlineOrder(
          orderId: 'PD-9042',
          customerName: 'সুমাইয়া আক্তার',
          address: 'রোড ৪, ব্লক সি, মিরপুর (৩০০ মি.)',
          distance: '৩০০ মিটার দূরে',
          items: ['চিনি ২ কেজি', 'রূপচাঁদা তেল ২ লিটার'],
          totalAmount: 650,
          isPrepaid: true,
          status: OrderStatus.pending,
        ),
        OnlineOrder(
          orderId: 'PD-9041',
          customerName: 'তানভীর হোসেন',
          address: 'বাড়ি ১২, মিরপুর-১০ (৫০০ মি.)',
          distance: '৫০০ মিটার দূরে',
          items: ['মিনিকেট চাল ১ বস্তা'],
          totalAmount: 1800,
          isPrepaid: false,
          status: OrderStatus.pending,
        ),
        OnlineOrder(
          orderId: 'PD-9039',
          customerName: 'রাফি আহমেদ',
          address: 'ব্লক ডি, মিরপুর-১১',
          distance: '৮০০ মিটার দূরে',
          items: ['তীর চিনি ৩ কেজি'],
          totalAmount: 420,
          isPrepaid: true,
          status: OrderStatus.packing,
        ),
      ];
    }
    if (quotations.isEmpty) {
      quotations = [
        QuotationRecord(
          id: 'QT-208',
          clientName: 'মেসার্স আল-আমিন ট্রেডার্স',
          amount: 12500,
          note: 'মসজিদ অনুষ্ঠানের নিত্যপণ্য',
          date: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ];
    }
  }

  static List<LedgerTransaction> _defaultMultiAccountSeedTransactions() {
    final now = DateTime.now();
    return [
      LedgerTransaction(
        id: 'tx_cash_3',
        customerName: 'করিম স্টোর (বাকি আদায়)',
        amount: 7500,
        type: TransactionType.cashIn,
        note: 'নগদ ক্যাশে আদায়',
        accountType: 'cash',
        timestamp: DateTime(now.year, now.month, now.day - 1, 14, 30),
      ),
      LedgerTransaction(
        id: 'tx_cash_4',
        customerName: 'দোকান স্টাফ ও নাস্তা বিল',
        amount: 1200,
        type: TransactionType.dueOut,
        note: 'দৈনিক ক্যাশ খরচ',
        accountType: 'cash',
        timestamp: now.subtract(const Duration(days: 4, hours: 2)),
      ),
      LedgerTransaction(
        id: 'tx_bank_1',
        customerName: 'মেসার্স আল-আমিন ট্রেডার্স',
        amount: 12500,
        type: TransactionType.cashIn,
        note: 'হোলসেল ব্যাংক ট্রান্সফার (DBBL)',
        accountType: 'bank',
        timestamp: now.subtract(const Duration(hours: 1)),
      ),
      LedgerTransaction(
        id: 'tx_bank_2',
        customerName: 'সিটি মিলস সাপ্লায়ার',
        amount: 8500,
        type: TransactionType.dueOut,
        note: 'ব্যাংক চেক পরিশোধ',
        accountType: 'bank',
        timestamp: now.subtract(const Duration(days: 1, hours: 4)),
      ),
      LedgerTransaction(
        id: 'tx_bank_3',
        customerName: 'দোকান মাসিক ভাড়া',
        amount: 15000,
        type: TransactionType.dueOut,
        note: 'ব্যাংক থেকে পরিশোধ',
        accountType: 'bank',
        timestamp: now.subtract(const Duration(days: 5)),
      ),
      LedgerTransaction(
        id: 'tx_bank_4',
        customerName: 'কাউন্টার ক্যাশ জমা',
        amount: 20000,
        type: TransactionType.cashIn,
        note: 'ব্যাংক ডিপোজিট',
        accountType: 'bank',
        timestamp: now.subtract(const Duration(days: 11)),
      ),
      LedgerTransaction(
        id: 'tx_mfs_1',
        customerName: 'সুমাইয়া আক্তার (বিকাশ)',
        amount: 2450,
        type: TransactionType.cashIn,
        note: 'PriyoDeal অনলাইন পেমেন্ট',
        accountType: 'mfs',
        timestamp: now.subtract(const Duration(minutes: 45)),
      ),
      LedgerTransaction(
        id: 'tx_mfs_2',
        customerName: 'তানভীর হোসেন (নগদ)',
        amount: 1800,
        type: TransactionType.cashIn,
        note: 'মোবাইল ব্যাংকিং বিক্রয়',
        accountType: 'mfs',
        timestamp: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      LedgerTransaction(
        id: 'tx_mfs_3',
        customerName: 'কুরিয়ার ও রিচার্জ বিল',
        amount: 650,
        type: TransactionType.dueOut,
        note: 'বিকাশ মার্চেন্ট খরচ',
        accountType: 'mfs',
        timestamp: now.subtract(const Duration(days: 3)),
      ),
      LedgerTransaction(
        id: 'tx_mfs_4',
        customerName: 'প্রিয়ডিল সাপ্তাহিক সেটেলমেন্ট',
        amount: 3400,
        type: TransactionType.cashIn,
        note: 'মার্চেন্ট MFS ওয়ালেটে জমা',
        accountType: 'mfs',
        timestamp: now.subtract(const Duration(days: 9)),
      ),
    ];
  }

  static List<LedgerTransaction> _defaultPartySeedTransactions() {
    final now = DateTime.now();
    return [
      LedgerTransaction(
        id: 'ptx_c1_1',
        partyId: 'cust_1',
        customerName: 'আবুল কাশেম (দর্জি)',
        amount: 3500,
        type: TransactionType.dueOut,
        note: 'বাকি বিক্রয় — চাল, তেল ও চিনি',
        accountType: 'ledger',
        timestamp: now.subtract(const Duration(days: 4, hours: 2)),
      ),
      LedgerTransaction(
        id: 'ptx_c1_2',
        partyId: 'cust_1',
        customerName: 'আবুল কাশেম (বাকি আদায়)',
        amount: 1150,
        type: TransactionType.cashIn,
        note: 'আংশিক বাকি আদায় (জের ৳ ২,৩৫০)',
        accountType: 'ledger',
        timestamp: DateTime(now.year, now.month, now.day - 1, 16, 15),
      ),
      LedgerTransaction(
        id: 'ptx_c2_1',
        partyId: 'cust_2',
        customerName: 'আনোয়ার সাহেব (মাস্টার)',
        amount: 1700,
        type: TransactionType.dueOut,
        note: 'বাকি বিক্রয় — মাসিক বাজার',
        accountType: 'ledger',
        timestamp: now.subtract(const Duration(days: 5)),
      ),
      LedgerTransaction(
        id: 'ptx_c2_2',
        partyId: 'cust_2',
        customerName: 'আনোয়ার সাহেব (বাকি আদায়)',
        amount: 500,
        type: TransactionType.cashIn,
        note: 'নগদ বাকি পরিশোধ (জের ৳ ১,২০০)',
        accountType: 'ledger',
        timestamp: now.subtract(const Duration(days: 2)),
      ),
      LedgerTransaction(
        id: 'ptx_c3_1',
        partyId: 'cust_3',
        customerName: 'জহিরুল ইসলাম',
        amount: 850,
        type: TransactionType.dueOut,
        note: 'বাকি বিক্রয় — ডিম ও সয়াবিন তেল',
        accountType: 'ledger',
        timestamp: now.subtract(const Duration(days: 3)),
      ),
      LedgerTransaction(
        id: 'ptx_s1_1',
        partyId: 'supp_1',
        customerName: 'সিটি মিলস হোলসেল ডিলার',
        amount: 23500,
        type: TransactionType.dueOut,
        note: 'পাইকারি পণ্য ক্রয় (চাল ও আটা বাকি)',
        accountType: 'ledger',
        timestamp: now.subtract(const Duration(days: 6)),
      ),
      LedgerTransaction(
        id: 'ptx_s1_2',
        partyId: 'supp_1',
        customerName: 'সিটি মিলস হোলসেল ডিলার (পরিশোধ)',
        amount: 8500,
        type: TransactionType.cashIn,
        note: 'সাপ্লায়ার বিল পরিশোধ (দেনা ৳ ১৫,০০০)',
        accountType: 'ledger',
        timestamp: DateTime(now.year, now.month, now.day - 1, 13, 20),
      ),
    ];
  }

  // ================= LIVE DYNAMIC GETTERS =================
  static double get totalBalance {
    _ensureDefaultsLoaded();
    return accounts.fold(0.0, (sum, a) => sum + a.balance);
  }

  static double get cashBalance {
    _ensureDefaultsLoaded();
    final match = accounts.where((a) => a.type == 'cash');
    return match.fold(0.0, (s, a) => s + a.balance);
  }

  static double get bankBalance {
    _ensureDefaultsLoaded();
    return accounts.where((a) => a.type == 'bank').fold(0.0, (s, a) => s + a.balance);
  }

  static double get mfsBalance {
    _ensureDefaultsLoaded();
    return accounts.where((a) => a.type == 'mfs').fold(0.0, (s, a) => s + a.balance);
  }

  static double get bankAndMfsBalance => bankBalance + mfsBalance;

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static double get cashInToday {
    _ensureDefaultsLoaded();
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.type == TransactionType.cashIn &&
            t.accountType != 'ledger' &&
            !t.id.startsWith('TRF-') &&
            _isSameDay(t.timestamp, now))
        .fold(0.0, (s, t) => s + t.amount);
  }

  static double get cashOutToday {
    _ensureDefaultsLoaded();
    final now = DateTime.now();
    return transactions
        .where((t) =>
            (t.type == TransactionType.dueOut || t.type == TransactionType.drawings) &&
            t.accountType != 'ledger' &&
            !t.id.startsWith('TRF-') &&
            _isSameDay(t.timestamp, now))
        .fold(0.0, (s, t) => s + t.amount);
  }

  static double get salesToday {
    _ensureDefaultsLoaded();
    final now = DateTime.now();
    final invSales = invoices
        .where((inv) => _isSameDay(inv.date, now))
        .fold(0.0, (s, inv) => s + inv.total);
    final seedCashSales = transactions
        .where((t) =>
            t.type == TransactionType.cashIn &&
            t.accountType != 'ledger' &&
            !t.id.startsWith('INV-') &&
            !t.id.startsWith('TRF-') &&
            !t.customerName.contains('আদায়') &&
            _isSameDay(t.timestamp, now))
        .fold(0.0, (s, t) => s + t.amount);
    final partyCreditSales = transactions
        .where((t) =>
            t.id.startsWith('CRD-') &&
            !t.note.contains('সাপ্লায়ার') &&
            _isSameDay(t.timestamp, now))
        .fold(0.0, (s, t) => s + t.amount);
    return invSales + seedCashSales + partyCreditSales;
  }

  static double get monthlyIncome => baseMonthlyIncome + cashInToday;
  static double get monthlySales => baseMonthlySales + salesToday;
  static double get monthlyExpenses => baseMonthlyExpenses + cashOutToday;
  static double get netProfit => monthlySales - monthlyExpenses;

  static double get totalCustomerDues {
    _ensureDefaultsLoaded();
    return parties.where((p) => p.type == 'customer' && p.dueBalance > 0).fold(0.0, (s, p) => s + p.dueBalance);
  }

  static double get totalSupplierPayables {
    _ensureDefaultsLoaded();
    return parties.where((p) => p.type == 'supplier' && p.dueBalance < 0).fold(0.0, (s, p) => s + p.dueBalance.abs());
  }

  static double get totalStockUnits {
    _ensureDefaultsLoaded();
    return products.fold(0.0, (s, p) => s + p.stock);
  }

  static double get totalStockValue {
    _ensureDefaultsLoaded();
    return products.fold(0.0, (s, p) => s + (p.stock * p.buyPrice));
  }

  static double get totalStockSellValue {
    _ensureDefaultsLoaded();
    return products.fold(0.0, (s, p) => s + (p.stock * p.sellPrice));
  }

  static int get lowStockCount {
    _ensureDefaultsLoaded();
    return products.where((p) => p.isLowStock).length;
  }

  static int get pendingOrderCount => orders.where((o) => o.status == OrderStatus.pending).length;

  static double get priyodealSettlementGross => 10000.0 + orders.where((o) => o.status == OrderStatus.completed).fold(0.0, (s, o) => s + o.totalAmount);
  static double get priyodealSettlementCommission => priyodealSettlementGross * 0.05;
  static double get priyodealSettlementNet => priyodealSettlementGross - priyodealSettlementCommission - 100.0;

  // Bengali numeral formatter
  static String toBn(num val) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    final rounded = val.round().toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = rounded.length - 1; i >= 0; i--) {
      final ch = rounded[i];
      final idx = en.indexOf(ch);
      buf.write(idx != -1 ? bn[idx] : ch);
      count++;
      if (count == 3 && i > 0) {
        buf.write(',');
      } else if (count > 3 && (count - 3) % 2 == 0 && i > 0) {
        buf.write(',');
      }
    }
    return buf.toString().split('').reversed.join();
  }

  static String formatTaka(num val) => '৳ ${toBn(val)}';

  static double balanceByType(String accountType) {
    if (accountType == 'bank') return bankBalance;
    if (accountType == 'mfs') return mfsBalance;
    return cashBalance;
  }

  static String accountTypeLabel(String accountType) {
    switch (accountType) {
      case 'bank':
        return 'ব্যাংক';
      case 'mfs':
        return 'মোবাইল ব্যাংকিং';
      default:
        return 'ক্যাশ (হাতে নগদ)';
    }
  }

  static String formatBnDate(DateTime dt) {
    const months = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
    return '${toBn(dt.day)} ${months[dt.month - 1]} ${toBn(dt.year)}';
  }

  static String formatBnDateTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minStr = toBn(dt.minute).padLeft(2, '০');
    return '${formatBnDate(dt)} • ${toBn(hour12)}:$minStr $period';
  }

  static Future<void> addAccountEntry({
    required String accountType,
    required String title,
    required double amount,
    required bool isDeposit,
    String note = '',
  }) async {
    final acc = _accountByType(accountType);
    if (isDeposit) {
      acc.balance += amount;
    } else {
      acc.balance = (acc.balance - amount).clamp(0, 99999999);
    }

    transactions.insert(
      0,
      LedgerTransaction(
        id: 'ACC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        customerName: title,
        amount: amount,
        type: isDeposit ? TransactionType.cashIn : TransactionType.dueOut,
        note: note.isEmpty ? '${accountTypeLabel(accountType)} এন্ট্রি' : note,
        accountType: accountType,
        branchName: activeOutletName,
        timestamp: DateTime.now(),
      ),
    );
    await save();
  }

  static PaymentAccount _accountByType(String type) {
    _ensureDefaultsLoaded();
    return accounts.firstWhere((a) => a.type == type, orElse: () => accounts.first);
  }

  // ================= PERSISTENCE =================
  static Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccKey, jsonEncode(accounts.map((a) => a.toJson()).toList()));
      await prefs.setString(_kProdKey, jsonEncode(products.map((p) => p.toJson()).toList()));
      await prefs.setString(_kPartyKey, jsonEncode(parties.map((p) => p.toJson()).toList()));
      await prefs.setString(_kTxKey, jsonEncode(transactions.map((t) => t.toJson()).toList()));
      await prefs.setString(_kInvKey, jsonEncode(invoices.map((i) => i.toJson()).toList()));
      await prefs.setString(_kNoteKey, jsonEncode(notes.map((n) => n.toJson()).toList()));
      await prefs.setString(_kCatKey, jsonEncode(categories));
    } catch (_) {}
  }

  // ================= ACTIONS =================
  static Future<BusinessSaleInvoice> addSale({
    required String customerName,
    required String customerPhone,
    required List<Map<String, dynamic>> items,
    required double subtotal,
    double discount = 0,
    double deliveryCharge = 0,
    double vatAmount = 0,
    required double total,
    required double paidAmount,
    required double dueAmount,
    required String paymentMethod,
    String accountType = 'cash',
    String? accountId,
  }) async {
    for (final item in items) {
      final pid = item['id'];
      final qty = (item['qty'] as num?)?.toDouble() ?? 1.0;
      final pIndex = products.indexWhere((p) => p.id == pid);
      if (pIndex != -1) {
        products[pIndex].stock = (products[pIndex].stock - qty).clamp(0, 999999);
      }
    }

    if (paidAmount > 0) {
      final targetAcc = (accountId != null && accountId.isNotEmpty)
          ? (accounts.where((a) => a.id == accountId).firstOrNull ?? _accountByType(accountType))
          : _accountByType(accountType);
      targetAcc.balance += paidAmount;
    }

    String? matchedPartyId;
    final existingIdx = parties.indexWhere((p) => p.name == customerName && p.type == 'customer');
    if (existingIdx != -1) {
      matchedPartyId = parties[existingIdx].id;
    }

    if (dueAmount > 0) {
      if (existingIdx != -1) {
        parties[existingIdx].dueBalance += dueAmount;
      } else if (customerName != 'সাধারণ ক্রেতা') {
        final newId = DateTime.now().millisecondsSinceEpoch.toString();
        matchedPartyId = newId;
        parties.insert(
          0,
          BusinessParty(
            id: newId,
            type: 'customer',
            name: customerName,
            phone: customerPhone,
            dueBalance: dueAmount,
          ),
        );
      }
    }

    final invNo = 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final invoice = BusinessSaleInvoice(
      invoiceNo: invNo,
      customerName: customerName,
      customerPhone: customerPhone,
      items: items,
      subtotal: subtotal,
      discount: discount,
      deliveryCharge: deliveryCharge,
      vatAmount: vatAmount,
      total: total,
      paidAmount: paidAmount,
      dueAmount: dueAmount,
      paymentMethod: paymentMethod,
      date: DateTime.now(),
    );
    invoices.insert(0, invoice);

    if (paidAmount > 0 || dueAmount == 0) {
      transactions.insert(
        0,
        LedgerTransaction(
          id: invNo,
          partyId: matchedPartyId,
          customerName: '$customerName (বিক্রয়)',
          amount: paidAmount > 0 ? paidAmount : total,
          type: TransactionType.cashIn,
          note: dueAmount > 0
              ? 'ইনভয়েস #$invNo (নগদ জমা • বাকি ${formatTaka(dueAmount)})'
              : 'ইনভয়েস #$invNo',
          accountType: accountType,
          branchName: activeOutletName,
          timestamp: DateTime.now(),
        ),
      );
    }

    if (dueAmount > 0) {
      transactions.insert(
        0,
        LedgerTransaction(
          id: '$invNo-DUE',
          partyId: matchedPartyId,
          customerName: '$customerName (বাকি বিক্রয়)',
          amount: dueAmount,
          type: TransactionType.dueOut,
          note: 'বাকি বিল #$invNo (মোট ${formatTaka(total)})',
          accountType: 'ledger',
          branchName: activeOutletName,
          timestamp: DateTime.now(),
        ),
      );
    }

    await save();
    return invoice;
  }

  static Future<void> addPurchase({
    required String supplierId,
    String? productId,
    double qty = 0,
    List<Map<String, dynamic>>? cartItems,
    required double totalAmount,
    required double paidAmount,
    required String accountType,
    String? accountId,
    String note = 'পণ্য ক্রয় / স্টক ইন',
  }) async {
    if (cartItems != null && cartItems.isNotEmpty) {
      var seq = 0;
      for (final it in cartItems) {
        final pid = it['id']?.toString();
        final itemName = (it['name'] ?? '').toString().trim();
        final q = (it['qty'] as num?)?.toDouble() ?? 0;
        final unitCost = (it['buyPrice'] as num?)?.toDouble() ?? 0;
        final explicitSell = (it['sellPrice'] as num?)?.toDouble() ?? 0;
        final unit = (it['unit'] ?? 'পিস').toString().trim();
        final cat = (it['category'] ?? 'নিত্যপণ্য').toString().trim();
        if (q <= 0) continue;

        var idx = pid != null && pid.isNotEmpty ? products.indexWhere((p) => p.id == pid) : -1;
        if (idx == -1 && itemName.isNotEmpty) {
          final lower = itemName.toLowerCase();
          idx = products.indexWhere((p) => p.name.trim().toLowerCase() == lower);
        }

        if (idx != -1) {
          products[idx].stock += q;
          if (unitCost > 0) products[idx].buyPrice = unitCost;
          if (explicitSell > 0) products[idx].sellPrice = explicitSell;
        } else if (itemName.isNotEmpty) {
          final resolvedBuy = unitCost > 0 ? unitCost : (totalAmount / q).roundToDouble();
          final resolvedSell = explicitSell > 0
              ? explicitSell
              : (resolvedBuy > 0 ? (resolvedBuy * 1.15).roundToDouble() : 100.0);
          final resolvedCat = cat.isEmpty ? 'নিত্যপণ্য' : cat;
          if (!categories.contains(resolvedCat)) categories.add(resolvedCat);
          final stamp = DateTime.now().millisecondsSinceEpoch + (seq++);
          final explicitSku = (it['sku'] ?? '').toString().trim();
          products.insert(
            0,
            BusinessProduct(
              id: 'prod_$stamp',
              name: itemName,
              sku: explicitSku.isNotEmpty
                  ? explicitSku
                  : 'PD-${stamp.toString().substring(stamp.toString().length - 4)}',
              unit: unit.isEmpty ? 'পিস' : unit,
              buyPrice: resolvedBuy,
              sellPrice: resolvedSell,
              stock: q,
              branch2Stock: 0,
              category: resolvedCat,
              warranty: 'প্রযোজ্য নয়',
              imageAsset: (it['imageAsset']?.toString().isNotEmpty == true)
                  ? it['imageAsset'].toString()
                  : defaultImageForProduct(itemName, resolvedCat),
            ),
          );
        }
      }
    } else if (productId != null && qty > 0) {
      final idx = products.indexWhere((p) => p.id == productId);
      if (idx != -1) {
        products[idx].stock += qty;
      }
    }

    if (paidAmount > 0) {
      final acc = (accountId != null && accountId.isNotEmpty)
          ? (accounts.where((a) => a.id == accountId).firstOrNull ?? _accountByType(accountType))
          : _accountByType(accountType);
      acc.balance = (acc.balance - paidAmount).clamp(0, 99999999);
    }

    final due = (totalAmount - paidAmount).clamp(0.0, 99999999.0);
    final sIdx = parties.indexWhere((p) => p.id == supplierId);
    final supplierName = sIdx != -1 ? parties[sIdx].name : 'সাপ্লায়ার';
    if (sIdx != -1 && due > 0) {
      parties[sIdx].dueBalance -= due; // negative means payable to supplier
    }

    transactions.insert(
      0,
      LedgerTransaction(
        id: 'PO-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        partyId: supplierId,
        customerName: 'ক্রয় ($supplierName)',
        amount: totalAmount,
        type: TransactionType.dueOut,
        note: due > 0 ? '$note (বাকি ${formatTaka(due)})' : note,
        accountType: paidAmount > 0 ? accountType : 'ledger',
        branchName: activeOutletName,
        timestamp: DateTime.now(),
      ),
    );

    await save();
  }

  static Future<void> addExpense({
    required String title,
    required double amount,
    required String accountType,
    String? accountId,
    required String note,
    bool isOwnerDrawing = false,
  }) async {
    final acc = (accountId != null && accountId.isNotEmpty)
        ? (accounts.where((a) => a.id == accountId).firstOrNull ?? _accountByType(accountType))
        : _accountByType(accountType);
    acc.balance = (acc.balance - amount).clamp(0, 99999999);

    transactions.insert(
      0,
      LedgerTransaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        customerName: title,
        amount: amount,
        type: isOwnerDrawing ? TransactionType.drawings : TransactionType.dueOut,
        note: isOwnerDrawing ? 'মালিকের উত্তোলন (Drawings)' : note,
        accountType: accountType,
        branchName: activeOutletName,
        timestamp: DateTime.now(),
      ),
    );

    await save();
  }

  static Future<void> updateExpenseTransaction({
    required String txId,
    required String title,
    required double newAmount,
    required String newAccountType,
    required String note,
  }) async {
    final idx = transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final old = transactions[idx];

    // Refund old account & deduct from new account
    final oldAcc = _accountByType(old.accountType);
    oldAcc.balance = (oldAcc.balance + old.amount).clamp(0, 99999999);
    final newAcc = _accountByType(newAccountType);
    newAcc.balance = (newAcc.balance - newAmount).clamp(0, 99999999);

    transactions[idx] = LedgerTransaction(
      id: old.id,
      customerName: title,
      amount: newAmount,
      type: old.type,
      note: note,
      accountType: newAccountType,
      branchName: old.branchName,
      timestamp: old.timestamp,
    );
    await save();
  }

  static Future<void> deleteExpenseTransaction(String txId) async {
    final idx = transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final old = transactions[idx];
    final acc = _accountByType(old.accountType);
    acc.balance = (acc.balance + old.amount).clamp(0, 99999999);
    transactions.removeAt(idx);
    await save();
  }

  static Future<void> reconcileCashBox({
    required double countedCash,
    required double ownerDrawings,
    String note = '',
  }) async {
    final acc = _accountByType('cash');
    final expected = acc.balance;
    final diff = (countedCash + ownerDrawings) - expected;
    acc.balance = countedCash;
    final extraNote = note.trim();

    if (ownerDrawings > 0) {
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'DRW-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
          customerName: 'মালিক নিল (ক্যাশ ক্লোজিং)',
          amount: ownerDrawings,
          type: TransactionType.drawings,
          note: extraNote.isEmpty ? "Owner's Drawings" : extraNote,
          accountType: 'cash',
          branchName: activeOutletName,
          timestamp: DateTime.now(),
        ),
      );
    }

    if (diff != 0) {
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'ADJ-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
          customerName: diff > 0 ? 'ক্যাশ বেচা (সমন্বিত)' : 'ক্যাশবক্স ঘাটতি সমন্বয়',
          amount: diff.abs(),
          type: diff > 0 ? TransactionType.cashIn : TransactionType.dueOut,
          note: extraNote.isEmpty ? 'দৈনিক ক্যাশ মিলাই' : 'দৈনিক ক্যাশ মিলাই • $extraNote',
          accountType: 'cash',
          branchName: activeOutletName,
          timestamp: DateTime.now(),
        ),
      );
    }
    await save();
  }

  static Future<void> transferStockBetweenBranches({
    required String productId,
    required double qty,
    required bool fromMainToBranch2,
    double transferCost = 0,
  }) async {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx != -1 && qty > 0) {
      if (fromMainToBranch2) {
        final actualQty = qty.clamp(0.0, products[idx].stock);
        products[idx].stock -= actualQty;
        products[idx].branch2Stock += actualQty;
      } else {
        final actualQty = qty.clamp(0.0, products[idx].branch2Stock);
        products[idx].branch2Stock -= actualQty;
        products[idx].stock += actualQty;
      }
    }
    if (transferCost > 0) {
      await addExpense(
        title: 'শাখা ট্রান্সফার খরচ',
        amount: transferCost,
        accountType: 'cash',
        note: 'পরিবহন ও লেবার চার্জ',
      );
    } else {
      await save();
    }
  }

  static List<String> unitsForCategory(String category) {
    final c = category.trim();
    if (c.contains('তেল') || c.contains('পানীয়') || c.contains('তরল') || c.contains('ঘি')) {
      return ['লিটার', 'মিলি', 'বোতল', 'জার', 'পিস'];
    }
    if (c.contains('চাল') || c.contains('ডাল') || c.contains('মসলা') || c.contains('আটা') || c.contains('শস্য')) {
      return ['কেজি', 'গ্রাম', 'বস্তা', 'মণ', 'প্যাকেট'];
    }
    if (c.contains('ইলেকট্রনিক্স') || c.contains('যন্ত্র') || c.contains('মোবাইল')) {
      return ['পিস', 'সেট', 'বক্স'];
    }
    if (c.contains('কাপড়') || c.contains('পোশাক') || c.contains('গজ')) {
      return ['পিস', 'গজ', 'ডজন', 'সেট'];
    }
    return ['পিস', 'কেজি', 'গ্রাম', 'লিটার', 'মিলি', 'বোতল', 'প্যাকেট', 'বস্তা', 'ডজন', 'হালি'];
  }

  static String defaultUnitForCategory(String category) => unitsForCategory(category).first;

  static String defaultImageForProduct(String name, String category) {
    final hay = '$name $category'.toLowerCase();
    if (hay.contains('তেল') || hay.contains('oil') || hay.contains('ঘি')) return 'assets/images/products/prod_oil.png';
    if (hay.contains('চাল') || hay.contains('rice') || hay.contains('ডাল') || hay.contains('আটা')) return 'assets/images/products/prod_rice.jpg';
    if (hay.contains('ডিম') || hay.contains('egg')) return 'assets/images/products/prod_eggs.jpg';
    if (hay.contains('দুধ') || hay.contains('milk') || hay.contains('চা')) return 'assets/images/products/prod_milk.png';
    if (hay.contains('কুকার') || hay.contains('ব্লেন্ডার') || hay.contains('ইলেকট্রনিক্স')) return 'assets/images/products/prod_cooker.png';
    return 'assets/images/products/prod_sugar.png';
  }

  static const List<CatalogProductTemplate> masterCatalog = [
    CatalogProductTemplate(name: 'রূপচাঁদা সয়াবিন তেল (১ লিটার)', category: 'তেল ও ঘি', unit: 'লিটার', buyPrice: 172, sellPrice: 185, imageAsset: 'assets/images/products/prod_oil.png', keywords: ['ত', 'তে', 'তেল', 'oil', 'soybean', 'rupchanda']),
    CatalogProductTemplate(name: 'রূপচাঁদা সয়াবিন তেল (৫ লিটার)', category: 'তেল ও ঘি', unit: 'লিটার', buyPrice: 830, sellPrice: 875, imageAsset: 'assets/images/products/prod_oil.png', keywords: ['ত', 'তে', 'তেল', 'oil', '5l']),
    CatalogProductTemplate(name: 'তীর ফোর্টিফাইড সয়াবিন তেল (১ লি.)', category: 'তেল ও ঘি', unit: 'লিটার', buyPrice: 168, sellPrice: 180, imageAsset: 'assets/images/products/prod_oil.png', keywords: ['ত', 'তে', 'তেল', 'teer', 'oil']),
    CatalogProductTemplate(name: 'পুষ্টি সয়াবিন তেল (২ লিটার)', category: 'তেল ও ঘি', unit: 'বোতল', buyPrice: 335, sellPrice: 360, imageAsset: 'assets/images/products/prod_oil.png', keywords: ['ত', 'তে', 'তেল', 'pusti', 'oil']),
    CatalogProductTemplate(name: 'রাঁধুনী খাঁটি সরিষার তেল (৫০০ মিলি)', category: 'তেল ও ঘি', unit: 'বোতল', buyPrice: 160, sellPrice: 185, imageAsset: 'assets/images/products/prod_oil.png', keywords: ['ত', 'তে', 'তেল', 'স', 'সরিষা', 'mustard', 'oil']),
    CatalogProductTemplate(name: 'মিনিকেট প্রিমিয়াম চাল (২৫ কেজি)', category: 'চাল ও ডাল', unit: 'বস্তা', buyPrice: 1650, sellPrice: 1800, imageAsset: 'assets/images/products/prod_rice.jpg', keywords: ['চ', 'চা', 'চাল', 'ম', 'মিনিকেট', 'rice']),
    CatalogProductTemplate(name: 'নাজিরশাইল চাল (৫ কেজি)', category: 'চাল ও ডাল', unit: 'কেজি', buyPrice: 410, sellPrice: 450, imageAsset: 'assets/images/products/prod_rice.jpg', keywords: ['চ', 'চা', 'চাল', 'নাজির', 'rice']),
    CatalogProductTemplate(name: 'প্রাণ চিনিগুড়া পোলাও চাল (১ কেজি)', category: 'চাল ও ডাল', unit: 'কেজি', buyPrice: 142, sellPrice: 160, imageAsset: 'assets/images/products/prod_rice.jpg', keywords: ['চ', 'চা', 'চাল', 'পোলাও', 'rice']),
    CatalogProductTemplate(name: 'দেশি মসুর ডাল (১ কেজি)', category: 'চাল ও ডাল', unit: 'কেজি', buyPrice: 128, sellPrice: 145, imageAsset: 'assets/images/products/prod_rice.jpg', keywords: ['ড', 'ডাল', 'dal']),
    CatalogProductTemplate(name: 'তীর পরিশোধিত চিনি (১ কেজি)', category: 'নিত্যপণ্য', unit: 'কেজি', buyPrice: 130, sellPrice: 140, imageAsset: 'assets/images/products/prod_sugar.png', keywords: ['চ', 'চি', 'চিনি', 'ত', 'তীর', 'sugar']),
    CatalogProductTemplate(name: 'ফ্রেশ আটা (২ কেজি প্যাকেট)', category: 'নিত্যপণ্য', unit: 'প্যাকেট', buyPrice: 112, sellPrice: 125, imageAsset: 'assets/images/products/prod_sugar.png', keywords: ['আ', 'আটা', 'atta', 'flour']),
    CatalogProductTemplate(name: 'এসিআই পিওর লবণ (১ কেজি)', category: 'নিত্যপণ্য', unit: 'কেজি', buyPrice: 36, sellPrice: 42, imageAsset: 'assets/images/products/prod_sugar.png', keywords: ['ল', 'লবণ', 'salt']),
    CatalogProductTemplate(name: 'ফ্রেশ মুরগির ডিম (১ হালি)', category: 'নিত্যপণ্য', unit: 'হালি', buyPrice: 46, sellPrice: 52, imageAsset: 'assets/images/products/prod_eggs.jpg', keywords: ['ড', 'ডি', 'ডিম', 'egg']),
    CatalogProductTemplate(name: 'ডানো ফুল ক্রিম গুঁড়া দুধ (৫০০ গ্রাম)', category: 'নিত্যপণ্য', unit: 'প্যাকেট', buyPrice: 410, sellPrice: 445, imageAsset: 'assets/images/products/prod_milk.png', keywords: ['দ', 'দু', 'দুধ', 'ড', 'milk', 'dano']),
    CatalogProductTemplate(name: 'আড়ং পাস্তুরিত তরল দুধ (১ লিটার)', category: 'পানীয় ও স্ন্যাক্স', unit: 'লিটার', buyPrice: 86, sellPrice: 95, imageAsset: 'assets/images/products/prod_milk.png', keywords: ['দ', 'দু', 'দুধ', 'milk', 'aarong']),
    CatalogProductTemplate(name: 'তাজা ব্ল্যাক চা পাতা (৪০০ গ্রাম)', category: 'পানীয় ও স্ন্যাক্স', unit: 'প্যাকেট', buyPrice: 215, sellPrice: 245, imageAsset: 'assets/images/products/prod_milk.png', keywords: ['ত', 'চ', 'চা', 'tea']),
    CatalogProductTemplate(name: 'ভিশন রাইস কুকার (২.৮ লি.)', category: 'ইলেকট্রনিক্স', unit: 'পিস', buyPrice: 2650, sellPrice: 3100, imageAsset: 'assets/images/products/prod_cooker.png', keywords: ['র', 'রাইস', 'ভ', 'cooker']),
    CatalogProductTemplate(name: 'প্যানাসনিক ৩-ইন-১ ব্লেন্ডার', category: 'ইলেকট্রনিক্স', unit: 'পিস', buyPrice: 5900, sellPrice: 6900, imageAsset: 'assets/images/products/prod_cooker.png', keywords: ['ব', 'ব্লেন্ডার', 'blender']),
  ];

  static List<CatalogProductTemplate> searchCatalogTemplates(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <CatalogProductTemplate>[];
    final seenNames = <String>{};

    // Match existing store products first + database templates
    for (final t in masterCatalog) {
      final hitName = t.name.toLowerCase().contains(q) || t.category.toLowerCase().contains(q);
      final hitKw = t.keywords.any((k) => k.startsWith(q) || k.contains(q));
      if (hitName || hitKw) {
        if (seenNames.add(t.name)) results.add(t);
      }
    }
    return results.take(6).toList();
  }

  static Future<void> addCategory(String cat) async {
    final trimmed = cat.trim();
    if (trimmed.isEmpty) return;
    if (!categories.contains(trimmed)) {
      categories.add(trimmed);
      await save();
    }
  }

  static Future<void> addQuickProduct({
    required String name,
    required String unit,
    double buyPrice = 0,
    double sellPrice = 0,
    double stock = 0,
    String category = 'নিত্যপণ্য',
    String warranty = 'প্রযোজ্য নয়',
    String? sku,
    String? imageAsset,
  }) async {
    if (!categories.contains(category)) {
      categories.add(category);
    }
    final resolvedSku = (sku != null && sku.trim().isNotEmpty)
        ? sku.trim()
        : 'PD-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}';
    products.insert(
      0,
      BusinessProduct(
        id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        sku: resolvedSku,
        unit: unit,
        buyPrice: buyPrice,
        sellPrice: sellPrice,
        stock: stock,
        branch2Stock: 0,
        category: category,
        warranty: warranty,
        imageAsset: (imageAsset != null && imageAsset.isNotEmpty)
            ? imageAsset
            : defaultImageForProduct(name, category),
      ),
    );
    await save();
  }

  static Future<void> updateProduct(
    BusinessProduct p, {
    String? name,
    String? category,
    String? unit,
    required double buyPrice,
    required double sellPrice,
    double? stock,
  }) async {
    if (name != null && name.trim().isNotEmpty) p.name = name.trim();
    if (category != null && category.trim().isNotEmpty) {
      p.category = category.trim();
      if (!categories.contains(p.category)) categories.add(p.category);
    }
    if (unit != null && unit.trim().isNotEmpty) p.unit = unit.trim();
    p.buyPrice = buyPrice.clamp(0, 99999999);
    p.sellPrice = sellPrice.clamp(0, 99999999);
    if (stock != null) p.stock = stock.clamp(0, 99999999);
    await save();
  }

  static List<LedgerTransaction> transactionsForParty(BusinessParty party) {
    final baseName = party.name.split(' (').first.trim();
    final list = transactions.where((t) {
      if (t.partyId != null) return t.partyId == party.id;
      return t.customerName.contains(party.name) || (baseName.length >= 3 && t.customerName.contains(baseName));
    }).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  static Future<void> addParty({
    required String type,
    required String name,
    required String phone,
    String? address,
    String? avatarPath,
    double openingDue = 0,
  }) async {
    final pid = 'pt_${DateTime.now().millisecondsSinceEpoch}';
    parties.insert(
      0,
      BusinessParty(
        id: pid,
        type: type,
        name: name,
        phone: phone,
        address: address,
        avatarPath: avatarPath,
        dueBalance: type == 'customer' ? openingDue : -openingDue,
      ),
    );
    if (openingDue > 0) {
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'OPEN-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
          partyId: pid,
          customerName: name,
          amount: openingDue,
          type: TransactionType.dueOut,
          note: type == 'customer' ? 'পূর্বের বাকি (জের)' : 'পূর্বের দেনা (জের)',
          accountType: 'ledger',
          branchName: activeOutletName,
          timestamp: DateTime.now(),
        ),
      );
    }
    await save();
  }

  static Future<void> updateParty({
    required String partyId,
    required String name,
    required String phone,
    String? address,
    String? avatarPath,
    double? dueBalance,
  }) async {
    final idx = parties.indexWhere((p) => p.id == partyId);
    if (idx == -1) return;
    final old = parties[idx];
    parties[idx] = BusinessParty(
      id: old.id,
      type: old.type,
      name: name,
      phone: phone,
      address: address,
      avatarPath: avatarPath,
      dueBalance: dueBalance ?? old.dueBalance,
    );
    await save();
  }

  static Future<void> updateStaffMember({
    required String staffId,
    required String name,
    required String role,
    required String permissionsSummary,
    String? avatarPath,
  }) async {
    final idx = staffMembers.indexWhere((s) => s.id == staffId);
    if (idx == -1) return;
    staffMembers[idx] = StaffMember(
      id: staffId,
      name: name,
      role: role,
      permissionsSummary: permissionsSummary,
      avatarPath: avatarPath,
    );
    await save();
  }

  static Future<void> recordPartyNewCredit({
    required String partyId,
    required double amount,
    required bool isSupplierCredit,
    String note = '',
    DateTime? timestamp,
  }) async {
    final idx = parties.indexWhere((p) => p.id == partyId);
    if (idx == -1 || amount <= 0) return;
    final party = parties[idx];
    if (isSupplierCredit) {
      party.dueBalance -= amount;
    } else {
      party.dueBalance += amount;
    }
    transactions.insert(
      0,
      LedgerTransaction(
        id: 'CRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        partyId: party.id,
        customerName: party.name,
        amount: amount,
        type: TransactionType.dueOut,
        note: note.trim().isNotEmpty
            ? note.trim()
            : (isSupplierCredit ? 'সাপ্লায়ার বাকি ক্রয় (নিলাম)' : 'দিলাম/বেচা (বাকি)'),
        accountType: 'ledger',
        branchName: activeOutletName,
        timestamp: timestamp ?? DateTime.now(),
      ),
    );
    await save();
  }

  static Future<void> recordDuePayment({
    required String partyId,
    required double amount,
    bool isSupplierPayment = false,
    String accountType = 'cash',
    String note = '',
    DateTime? timestamp,
  }) async {
    final partyIndex = parties.indexWhere((p) => p.id == partyId);
    if (partyIndex != -1) {
      final txTime = timestamp ?? DateTime.now();
      if (isSupplierPayment) {
        parties[partyIndex].dueBalance += amount;
        final acc = _accountByType(accountType);
        acc.balance = (acc.balance - amount).clamp(0, 99999999);
        transactions.insert(
          0,
          LedgerTransaction(
            id: 'SPAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
            partyId: parties[partyIndex].id,
            customerName: '${parties[partyIndex].name} (দিলাম/পরিশোধ)',
            amount: amount,
            type: TransactionType.dueOut,
            note: note.trim().isEmpty ? 'সাপ্লায়ার পরিশোধ (${accountTypeLabel(accountType)})' : note.trim(),
            accountType: accountType,
            branchName: activeOutletName,
            timestamp: txTime,
          ),
        );
      } else {
        parties[partyIndex].dueBalance -= amount;
        _accountByType(accountType).balance += amount;
        transactions.insert(
          0,
          LedgerTransaction(
            id: 'CPAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
            partyId: parties[partyIndex].id,
            customerName: '${parties[partyIndex].name} (পেলাম)',
            amount: amount,
            type: TransactionType.cashIn,
            note: note.trim().isEmpty ? 'বাকি আদায় / পেলাম (${accountTypeLabel(accountType)})' : note.trim(),
            accountType: accountType,
            branchName: activeOutletName,
            timestamp: txTime,
          ),
        );
      }
      await save();
    }
  }

  static Future<void> advanceOrderStatus(OnlineOrder order) async {
    if (order.status == OrderStatus.pending) {
      order.status = OrderStatus.packing;
    } else if (order.status == OrderStatus.packing) {
      order.status = OrderStatus.readyForPickup;
    } else if (order.status == OrderStatus.readyForPickup) {
      order.status = OrderStatus.completed;
      _accountByType('mfs').balance += order.merchantPayable;
      transactions.insert(
        0,
        LedgerTransaction(
          id: order.orderId,
          customerName: '${order.customerName} (অনলাইন অর্ডার)',
          amount: order.merchantPayable,
          type: TransactionType.cashIn,
          note: 'প্রিয়ডিল সেটেলমেন্ট (৫% কমিশন বাদে)',
          accountType: 'mfs',
          timestamp: DateTime.now(),
        ),
      );
      await save();
    }
  }

  static Future<void> transferFunds({
    required String fromAccId,
    required String toAccId,
    required double amount,
    String note = '',
    DateTime? timestamp,
  }) async {
    final fromAcc = accounts.firstWhere((a) => a.id == fromAccId);
    final toAcc = accounts.firstWhere((a) => a.id == toAccId);
    if (fromAcc.balance >= amount) {
      fromAcc.balance -= amount;
      toAcc.balance += amount;
      final now = DateTime.now();
      final txTime = timestamp ?? now;
      final tsId = now.millisecondsSinceEpoch.toString().substring(7);
      final routeLabel = '${fromAcc.name} → ${toAcc.name}';
      final fullNote = note.trim().isEmpty
          ? routeLabel
          : '$routeLabel (${note.trim()})';
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'TRF-OUT-$tsId',
          customerName: 'ফান্ড ট্রান্সফার (${toAcc.name})',
          amount: amount,
          type: TransactionType.dueOut,
          note: fullNote,
          accountType: fromAcc.type,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'TRF-IN-$tsId',
          customerName: 'ফান্ড গ্রহণ (${fromAcc.name})',
          amount: amount,
          type: TransactionType.cashIn,
          note: fullNote,
          accountType: toAcc.type,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
      await save();
    }
  }

  static Future<void> recordSaleReturn({
    required String partyId,
    required String partyName,
    required String productId,
    required double qty,
    required double rate,
    required bool isExchange,
    String? exchangeProductId,
    double exchangeQty = 1,
    double exchangeRate = 0,
    required String reason,
    String adjustmentMode = 'due', // 'due' | 'cash' | 'mfs' | 'bank'
    DateTime? timestamp,
  }) async {
    if (qty <= 0 || rate < 0) return;
    final pIdx = products.indexWhere((p) => p.id == productId);
    final retProdName = pIdx != -1 ? products[pIdx].name : 'পণ্য';
    if (pIdx != -1) {
      products[pIdx].stock += qty;
    }

    final now = DateTime.now();
    final txTime = timestamp ?? now;
    final tsId = now.millisecondsSinceEpoch.toString().substring(7);
    final returnTotal = qty * rate;

    String exProdName = '';
    double exchangeTotal = 0;
    if (isExchange && exchangeProductId != null && exchangeQty > 0) {
      final exIdx = products.indexWhere((p) => p.id == exchangeProductId);
      if (exIdx != -1) {
        exProdName = products[exIdx].name;
        products[exIdx].stock = (products[exIdx].stock - exchangeQty).clamp(0, 999999);
      }
      exchangeTotal = exchangeQty * exchangeRate;
    }

    final netDiff = exchangeTotal - returnTotal; // >0 customer pays extra; <0 customer gets refund/due reduced
    final partyIdx = parties.indexWhere((p) => p.id == partyId);

    if (isExchange) {
      if (adjustmentMode == 'due' && partyIdx != -1) {
        parties[partyIdx].dueBalance += netDiff;
      } else {
        final accType = adjustmentMode == 'due' ? 'cash' : adjustmentMode;
        final acc = _accountByType(accType);
        acc.balance = (acc.balance + netDiff).clamp(0, 99999999);
      }
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'RET-EX-$tsId',
          partyId: partyIdx != -1 ? partyId : null,
          customerName: '$partyName (বিক্রয় ফেরত • বদল)',
          amount: returnTotal,
          type: netDiff >= 0 ? TransactionType.cashIn : TransactionType.dueOut,
          note: '$retProdName (${toBn(qty)}×) ⇄ $exProdName (${toBn(exchangeQty)}×) • কারণ: $reason',
          accountType: adjustmentMode == 'due' ? 'ledger' : adjustmentMode,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
    } else {
      baseMonthlySales = (baseMonthlySales - returnTotal).clamp(0, 99999999);
      if (adjustmentMode == 'due' && partyIdx != -1) {
        parties[partyIdx].dueBalance -= returnTotal;
      } else {
        final accType = adjustmentMode == 'due' ? 'cash' : adjustmentMode;
        final acc = _accountByType(accType);
        acc.balance = (acc.balance - returnTotal).clamp(0, 99999999);
      }
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'RET-SALE-$tsId',
          partyId: partyIdx != -1 ? partyId : null,
          customerName: '$partyName (বিক্রয় ফেরত)',
          amount: returnTotal,
          type: TransactionType.dueOut,
          note: '$retProdName (${toBn(qty)}×) • সম্পূর্ণ ফেরত • কারণ: $reason',
          accountType: adjustmentMode == 'due' ? 'ledger' : adjustmentMode,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
    }

    await save();
  }

  static Future<void> recordPurchaseReturn({
    required String supplierId,
    required String supplierName,
    required String productId,
    required double qty,
    required double rate,
    required bool isExchange,
    String? exchangeProductId,
    double exchangeQty = 1,
    double exchangeRate = 0,
    required String reason,
    String adjustmentMode = 'due', // 'due' | 'cash' | 'mfs' | 'bank'
    DateTime? timestamp,
  }) async {
    if (qty <= 0 || rate < 0) return;
    final pIdx = products.indexWhere((p) => p.id == productId);
    final retProdName = pIdx != -1 ? products[pIdx].name : 'পণ্য';
    if (pIdx != -1) {
      products[pIdx].stock = (products[pIdx].stock - qty).clamp(0, 999999);
    }

    final now = DateTime.now();
    final txTime = timestamp ?? now;
    final tsId = now.millisecondsSinceEpoch.toString().substring(7);
    final returnTotal = qty * rate;

    String exProdName = '';
    double exchangeTotal = 0;
    if (isExchange && exchangeProductId != null && exchangeQty > 0) {
      final exIdx = products.indexWhere((p) => p.id == exchangeProductId);
      if (exIdx != -1) {
        exProdName = products[exIdx].name;
        products[exIdx].stock += exchangeQty;
      }
      exchangeTotal = exchangeQty * exchangeRate;
    }

    final netDiff = exchangeTotal - returnTotal;
    final supIdx = parties.indexWhere((p) => p.id == supplierId);

    if (isExchange) {
      if (adjustmentMode == 'due' && supIdx != -1) {
        parties[supIdx].dueBalance -= netDiff;
      } else {
        final accType = adjustmentMode == 'due' ? 'cash' : adjustmentMode;
        final acc = _accountByType(accType);
        acc.balance = (acc.balance - netDiff).clamp(0, 99999999);
      }
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'RET-PUR-EX-$tsId',
          partyId: supIdx != -1 ? supplierId : null,
          customerName: '$supplierName (ক্রয় ফেরত • বদল)',
          amount: returnTotal,
          type: TransactionType.cashIn,
          note: '$retProdName (${toBn(qty)}×) ⇄ $exProdName (${toBn(exchangeQty)}×) • কারণ: $reason',
          accountType: adjustmentMode == 'due' ? 'ledger' : adjustmentMode,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
    } else {
      baseMonthlyExpenses = (baseMonthlyExpenses - returnTotal).clamp(0, 99999999);
      if (adjustmentMode == 'due' && supIdx != -1) {
        parties[supIdx].dueBalance += returnTotal;
      } else {
        final accType = adjustmentMode == 'due' ? 'cash' : adjustmentMode;
        _accountByType(accType).balance += returnTotal;
      }
      transactions.insert(
        0,
        LedgerTransaction(
          id: 'RET-PUR-$tsId',
          partyId: supIdx != -1 ? supplierId : null,
          customerName: '$supplierName (ক্রয় ফেরত)',
          amount: returnTotal,
          type: TransactionType.cashIn,
          note: '$retProdName (${toBn(qty)}×) • সম্পূর্ণ ফেরত • কারণ: $reason',
          accountType: adjustmentMode == 'due' ? 'ledger' : adjustmentMode,
          branchName: activeOutletName,
          timestamp: txTime,
        ),
      );
    }

    await save();
  }
}
