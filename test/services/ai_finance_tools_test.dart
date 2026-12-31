import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:myduit/models/asset_model.dart';
import 'package:myduit/models/budget_model.dart';
import 'package:myduit/models/custom_category_model.dart';
import 'package:myduit/models/debt_model.dart';
import 'package:myduit/models/savings_goal_model.dart';
import 'package:myduit/models/subscription_model.dart';
import 'package:myduit/models/transaction_model.dart';
import 'package:myduit/models/wallet_model.dart';
import 'package:myduit/services/ai_finance_tools.dart';
import 'package:myduit/services/database_service.dart';

class _FakeDb extends Fake implements DatabaseService {
  final transactions = <TransactionModel>[
    _tx('Gaji', 8000000, DateTime(2026, 11, 1), income: true),
    _tx('Kopi susu', 25000, DateTime(2026, 11, 30, 23, 59, 59, 500)),
    _tx('Belanja bulanan', 750000, DateTime(2026, 12, 3)),
    _tx('Hosting', 12.5, DateTime(2026, 12, 4), wallet: 'usd'),
    _tx('Pakan kucing', 90000, DateTime(2026, 12, 5), custom: 'cat', note: 'rahasia'),
  ];

  static TransactionModel _tx(
    String title,
    double amount,
    DateTime date, {
    bool income = false,
    String wallet = 'idr',
    String? custom,
    String? note,
  }) => TransactionModel(
    title: title,
    amount: amount,
    date: date,
    type: income ? TransactionType.income : TransactionType.expense,
    category: income
        ? TransactionCategory.salary
        : custom != null
        ? TransactionCategory.other
        : TransactionCategory.shopping,
    walletId: wallet,
    customCategoryId: custom,
    note: note,
  );

  @override
  Future<List<TransactionModel>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) async => [
    for (final t in transactions)
      if (!t.date.isBefore(start) && !t.date.isAfter(end)) t,
  ];

  @override
  Future<List<TransactionModel>> getTransactionsByMonth(int y, int m) =>
      getTransactionsByDateRange(DateTime(y, m), DateTime(y, m + 1));

  @override
  Future<List<WalletModel>> getAllWallets() async => [
    WalletModel(id: 'idr', name: 'BCA'),
    WalletModel(id: 'usd', name: 'Dolar', currencyCode: 'USD'),
  ];

  @override
  Future<double> getWalletBalance(String id) async => id == 'idr' ? 1000 : 2.5;

  @override
  Future<List<CustomCategoryModel>> getAllCustomCategories() async => [
    CustomCategoryModel(id: 'cat', name: 'Kucing', emoji: '🐱', isIncome: false),
  ];

  @override
  Future<List<BudgetModel>> getBudgets(int y, int m) async => [
    BudgetModel(
      category: TransactionCategory.shopping,
      monthlyLimit: 1000000,
      year: y,
      month: m,
    ),
    BudgetModel(
      category: TransactionCategory.other,
      customCategoryId: 'cat',
      monthlyLimit: 100000,
      year: y,
      month: m,
    ),
  ];

  @override
  Future<List<AssetModel>> getAllAssets() async => [];
  @override
  Future<List<SavingsGoalModel>> getAllSavingsGoals() async => [];
  @override
  Future<List<SubscriptionModel>> getAllSubscriptions() async => [];
  @override
  Future<List<DebtModel>> getAllDebts() async => [
    DebtModel(personName: 'Budi', amount: 500000, type: DebtType.iOwe, note: 'privat'),
    DebtModel(personName: 'Sari', amount: 1, type: DebtType.iOwe, isSettled: true),
  ];
}

void main() {
  final tools = AiFinanceTools(database: _FakeDb());

  test('monthly summary covers several months and separates currencies', () async {
    final result = await tools.run('ringkasan_bulanan', {
      'dari_bulan': '2026-10',
      'sampai_bulan': '2026-12',
    });
    final months = result['bulan'] as List;
    expect(months.map((m) => m['bulan']), ['2026-10', '2026-11', '2026-12']);
    expect(months[0]['jumlah_transaksi'], 0);
    // The last half second of November must not fall between two months.
    expect(months[1]['per_mata_uang']['IDR'], {
      'pemasukan': 8000000,
      'pengeluaran': 25000,
      'pengeluaran_per_kategori': {'Belanja': 25000},
    });
    expect(months[2]['per_mata_uang']['IDR']['pengeluaran_per_kategori'], {
      'Belanja': 750000,
      'Kucing': 90000,
    });
    expect(months[2]['per_mata_uang']['USD']['pengeluaran'], 12.5);
  });

  test('search filters, sorts, and totals beyond the limit', () async {
    final result = await tools.run('cari_transaksi', {
      'dari_tanggal': '2026-11-01',
      'sampai_tanggal': '2026-12-31',
      'jenis': 'pengeluaran',
      'urutkan': 'terbesar',
      'batas': 1,
    });
    expect(result['jumlah_cocok'], 4);
    expect((result['transaksi'] as List).single['judul'], 'Belanja bulanan');
    expect(result['total_per_mata_uang']['IDR']['pengeluaran'], 865000);

    final byCategory = await tools.run('cari_transaksi', {
      'dari_tanggal': '2026-12-01',
      'sampai_tanggal': '2026-12-31',
      'kata_kunci': 'KUCING',
    });
    expect(byCategory['jumlah_cocok'], 1);
  });

  test('budgets match built-in and custom categories separately', () async {
    final result = await tools.run('anggaran_bulan', {'bulan': '2026-12'});
    final budgets = result['anggaran'] as List;
    expect(budgets.map((b) => (b['kategori'], b['terpakai'])), [
      ('Belanja', 750000),
      ('Kucing', 90000),
    ]);
  });

  test('names of people and notes are never sent', () async {
    final sent = jsonEncode([
      await tools.run('posisi_keuangan', {}),
      await tools.run('cari_transaksi', {
        'dari_tanggal': '2026-01-01',
        'sampai_tanggal': '2026-12-31',
      }),
    ]);
    for (final private in ['Budi', 'Sari', 'privat', 'rahasia']) {
      expect(sent, isNot(contains(private)));
    }
    expect(sent, contains('500000'));
  });

  test('names of people are removed from titles and cannot be searched', () async {
    final db = _FakeDb();
    for (final title in [
      'Bayar Hutang: Budi',
      'Terima Piutang: Orang Terhapus',
      'Makan bareng SARI',
      'Budidaya lele',
    ]) {
      db.transactions.add(_FakeDb._tx(title, 1000, DateTime(2027, 1, 5)));
    }
    final tools = AiFinanceTools(database: db);
    Future<Map<String, dynamic>> search([String? keyword]) =>
        tools.run('cari_transaksi', {
          'dari_tanggal': '2027-01-01',
          'sampai_tanggal': '2027-01-31',
          'kata_kunci': ?keyword,
        });

    final titles = ((await search())['transaksi'] as List).map((t) => t['judul']);
    expect(titles, unorderedEquals([
      'Bayar Hutang',
      'Terima Piutang',
      'Makan bareng [nama]',
      'Budidaya lele',
    ]));
    expect((await search('sari'))['jumlah_cocok'], 0);
    expect((await search('terhapus'))['jumlah_cocok'], 0);
  });

  test('bad arguments return an error the model can read', () async {
    for (final (name, args) in [
      ('ringkasan_bulanan', {'dari_bulan': 'Mei', 'sampai_bulan': '2026-12'}),
      ('ringkasan_bulanan', {'dari_bulan': '2020-01', 'sampai_bulan': '2026-12'}),
      ('ringkasan_bulanan', {'dari_bulan': '2026-12', 'sampai_bulan': '2026-01'}),
      ('cari_transaksi', {'dari_tanggal': '2026-02-31', 'sampai_tanggal': '2026-03-01'}),
      ('hapus_semua', <String, dynamic>{}),
    ]) {
      expect(await tools.run(name, args), contains('error'), reason: '$name $args');
    }
  });
}
