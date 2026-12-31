import '../models/asset_model.dart';
import '../models/custom_category_model.dart';
import '../models/debt_model.dart';
import '../models/subscription_model.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import 'database_service.dart';

/// Read-only functions the AI may call to look things up in the database.
///
/// They read SQLite directly instead of TransactionProvider, which only holds
/// the month selected on screen. Nothing here writes. Transaction notes and
/// wallet ids are left out of what is sent, and the names of people on debts are
/// removed from every piece of text (debt payments put them in the title).
class AiFinanceTools {
  static const maxMonths = 24;
  static const maxTransactions = 50;

  final DatabaseService _db;

  AiFinanceTools({DatabaseService? database})
    : _db = database ?? DatabaseService();

  static const declarations = <Map<String, dynamic>>[
    {
      'name': 'ringkasan_bulanan',
      'description':
          'Total pemasukan, pengeluaran, dan pengeluaran per kategori untuk setiap bulan dalam rentang. Pakai untuk tren, perbandingan bulan, dan evaluasi umum. Maksimal 24 bulan.',
      'parameters': {
        'type': 'object',
        'properties': {
          'dari_bulan': {'type': 'string', 'description': 'Format YYYY-MM'},
          'sampai_bulan': {'type': 'string', 'description': 'Format YYYY-MM'},
        },
        'required': ['dari_bulan', 'sampai_bulan'],
      },
    },
    {
      'name': 'cari_transaksi',
      'description':
          'Cari transaksi dalam rentang tanggal. Mengembalikan jumlah dan total semua yang cocok, plus daftar transaksinya (maksimal 50).',
      'parameters': {
        'type': 'object',
        'properties': {
          'dari_tanggal': {'type': 'string', 'description': 'Format YYYY-MM-DD'},
          'sampai_tanggal': {
            'type': 'string',
            'description': 'Format YYYY-MM-DD, termasuk hari itu',
          },
          'kata_kunci': {
            'type': 'string',
            'description': 'Dicocokkan dengan judul, kategori, dan tag',
          },
          'jenis': {
            'type': 'string',
            'enum': ['pemasukan', 'pengeluaran'],
          },
          'urutkan': {
            'type': 'string',
            'enum': ['terbaru', 'terbesar'],
          },
          'batas': {'type': 'integer', 'description': '1 sampai 50, bawaan 20'},
        },
        'required': ['dari_tanggal', 'sampai_tanggal'],
      },
    },
    {
      'name': 'anggaran_bulan',
      'description':
          'Batas anggaran per kategori untuk satu bulan beserta yang sudah terpakai.',
      'parameters': {
        'type': 'object',
        'properties': {
          'bulan': {'type': 'string', 'description': 'Format YYYY-MM'},
        },
        'required': ['bulan'],
      },
    },
    {
      'name': 'posisi_keuangan',
      'description':
          'Kondisi saat ini: saldo tiap dompet, aset, tujuan tabungan, hutang dan piutang yang belum lunas, serta langganan aktif.',
    },
  ];

  /// Short Indonesian label shown to the user for each function.
  static String labelFor(String name) => switch (name) {
    'ringkasan_bulanan' => 'ringkasan bulanan',
    'cari_transaksi' => 'transaksi',
    'anggaran_bulan' => 'anggaran',
    'posisi_keuangan' => 'saldo, aset, tabungan & hutang',
    _ => name,
  };

  /// Runs a function by name. Bad arguments come back as an `error` entry so
  /// the model can correct itself instead of the whole chat failing.
  Future<Map<String, dynamic>> run(
    String name,
    Map<String, dynamic> args,
  ) async {
    try {
      return switch (name) {
        'ringkasan_bulanan' => await _monthlySummary(args),
        'cari_transaksi' => await _searchTransactions(args),
        'anggaran_bulan' => await _budgets(args),
        'posisi_keuangan' => await _position(),
        _ => {'error': 'Fungsi tidak dikenal: $name'},
      };
    } on FormatException catch (e) {
      return {'error': e.message};
    } catch (_) {
      return {'error': 'Data tidak bisa dibaca'};
    }
  }

  Future<Map<String, dynamic>> _monthlySummary(Map<String, dynamic> args) async {
    final from = _month(args['dari_bulan']);
    final to = _month(args['sampai_bulan']);
    final count = (to.year - from.year) * 12 + to.month - from.month + 1;
    if (count < 1) {
      throw const FormatException('dari_bulan harus sebelum sampai_bulan');
    }
    if (count > maxMonths) {
      throw const FormatException('Rentang maksimal $maxMonths bulan');
    }

    final transactions = await _db.getTransactionsByDateRange(
      from,
      _endOfDay(DateTime(to.year, to.month + 1, 0)),
    );
    final names = await _Names.load(_db);

    final byMonth = <String, List<TransactionModel>>{};
    for (final t in transactions) {
      byMonth.putIfAbsent(_monthKey(t.date), () => []).add(t);
    }

    return {
      'bulan': [
        for (var i = 0; i < count; i++)
          _summarize(
            _monthKey(DateTime(from.year, from.month + i)),
            byMonth[_monthKey(DateTime(from.year, from.month + i))] ?? const [],
            names,
          ),
      ],
    };
  }

  Map<String, dynamic> _summarize(
    String month,
    List<TransactionModel> transactions,
    _Names names,
  ) {
    final currencies = <String, List<TransactionModel>>{};
    for (final t in transactions) {
      currencies.putIfAbsent(names.currency(t), () => []).add(t);
    }
    return {
      'bulan': month,
      'jumlah_transaksi': transactions.length,
      'per_mata_uang': {
        for (final MapEntry(key: currency, value: list) in currencies.entries)
          currency: {
            'pemasukan': _sum(list, TransactionType.income),
            'pengeluaran': _sum(list, TransactionType.expense),
            'pengeluaran_per_kategori': _byCategory(list, names),
          },
      },
    };
  }

  Future<Map<String, dynamic>> _searchTransactions(
    Map<String, dynamic> args,
  ) async {
    final from = _date(args['dari_tanggal']);
    final to = _date(args['sampai_tanggal']);
    if (to.isBefore(from)) {
      throw const FormatException('dari_tanggal harus sebelum sampai_tanggal');
    }
    final keyword = (args['kata_kunci'] as String? ?? '').trim().toLowerCase();
    final type = switch (args['jenis']) {
      'pemasukan' => TransactionType.income,
      'pengeluaran' => TransactionType.expense,
      _ => null,
    };
    final limit = ((args['batas'] as num?)?.toInt() ?? 20).clamp(
      1,
      maxTransactions,
    );

    final names = await _Names.load(_db);
    final all = await _db.getTransactionsByDateRange(from, _endOfDay(to));
    final matches = all.where((t) {
      if (type != null && t.type != type) return false;
      if (keyword.isEmpty) return true;
      // Search the cleaned text, so a hidden name can't be confirmed by guessing.
      return names.clean(t.title).toLowerCase().contains(keyword) ||
          names.category(t).toLowerCase().contains(keyword) ||
          t.tags.any((tag) => names.clean(tag).toLowerCase().contains(keyword));
    }).toList();

    // The query puts pinned transactions first, so always sort again.
    matches.sort(
      args['urutkan'] == 'terbesar'
          ? (a, b) => b.amount.compareTo(a.amount)
          : (a, b) => b.date.compareTo(a.date),
    );

    final totals = <String, Map<String, num>>{};
    for (final t in matches) {
      final total = totals.putIfAbsent(
        names.currency(t),
        () => {'pemasukan': 0, 'pengeluaran': 0},
      );
      final key = _typeName(t.type);
      total[key] = _num(total[key]! + t.amount);
    }

    return {
      'jumlah_cocok': matches.length,
      'total_per_mata_uang': totals,
      'transaksi': [
        for (final t in matches.take(limit))
          {
            'tanggal': _dateKey(t.date),
            'judul': names.clean(t.title),
            'jumlah': _num(t.amount),
            'mata_uang': names.currency(t),
            'jenis': _typeName(t.type),
            'kategori': names.category(t),
            if (t.tags.isNotEmpty) 'tag': t.tags.map(names.clean).toList(),
          },
      ],
    };
  }

  Future<Map<String, dynamic>> _budgets(Map<String, dynamic> args) async {
    final month = _month(args['bulan']);
    final budgets = await _db.getBudgets(month.year, month.month);
    final transactions = await _db.getTransactionsByMonth(
      month.year,
      month.month,
    );
    final names = await _Names.load(_db);

    return {
      'bulan': _monthKey(month),
      'catatan':
          'Hanya transaksi rupiah. Sisa anggaran bulan lalu yang ikut terbawa belum dihitung di batas.',
      'anggaran': [
        for (final b in budgets)
          {
            'kategori': b.customCategoryId != null
                ? names.clean(
                    names.custom[b.customCategoryId] ?? 'Kategori terhapus',
                  )
                : b.category.label,
            'batas': _num(b.monthlyLimit),
            'terpakai': _sum(
              transactions.where(
                (t) =>
                    names.currency(t) == 'IDR' &&
                    (b.customCategoryId != null
                        ? t.customCategoryId == b.customCategoryId
                        : t.customCategoryId == null &&
                              t.category == b.category),
              ),
              TransactionType.expense,
            ),
            'sisa_terbawa_aktif': b.isRollover,
          },
      ],
    };
  }

  Future<Map<String, dynamic>> _position() async {
    final names = await _Names.load(_db);
    final wallets = await _db.getAllWallets();
    final balances = <Map<String, dynamic>>[];
    for (final w in wallets) {
      balances.add({
        'nama': names.clean(w.name),
        'mata_uang': w.currencyCode,
        'saldo': _num(await _db.getWalletBalance(w.id)),
      });
    }
    final assets = await _db.getAllAssets();
    final goals = await _db.getAllSavingsGoals();
    final debts = await _db.getAllDebts();
    final subscriptions = await _db.getAllSubscriptions();

    return {
      'dompet': balances,
      'aset': [
        for (final a in assets)
          {
            'nama': names.clean(a.name),
            'jenis': a.type.label,
            'nilai': _num(a.amount),
          },
      ],
      'tujuan_tabungan': [
        for (final g in goals)
          {
            'nama': names.clean(g.title),
            'target': _num(g.targetAmount),
            'terkumpul': _num(g.currentAmount),
            if (g.targetDate != null) 'tenggat': _dateKey(g.targetDate!),
          },
      ],
      'hutang_piutang_belum_lunas': [
        for (final d in debts.where((d) => !d.isFullyPaid))
          {
            'jenis': d.type.shortLabel,
            'sisa': _num(d.remainingAmount),
            if (d.dueDate != null) 'jatuh_tempo': _dateKey(d.dueDate!),
          },
      ],
      'langganan_aktif': [
        for (final s in subscriptions.where((s) => s.isActive))
          {
            'nama': names.clean(s.name),
            'jumlah': _num(s.amount),
            'siklus': s.billingCycle.label,
            'biaya_per_bulan': _num(s.monthlyCost),
          },
      ],
    };
  }

  // ── Helpers ──

  static num _sum(Iterable<TransactionModel> list, TransactionType type) =>
      _num(
        list.where((t) => t.type == type).fold(0.0, (sum, t) => sum + t.amount),
      );

  static Map<String, num> _byCategory(
    List<TransactionModel> list,
    _Names names,
  ) {
    final totals = <String, num>{};
    for (final t in list.where((t) => t.type == TransactionType.expense)) {
      final category = names.category(t);
      totals[category] = _num((totals[category] ?? 0) + t.amount);
    }
    return totals;
  }

  static String _typeName(TransactionType type) =>
      type == TransactionType.income ? 'pemasukan' : 'pengeluaran';

  /// Whole amounts without a trailing ".0", others with two decimals.
  static num _num(num value) => value == value.roundToDouble()
      ? value.round()
      : double.parse(value.toStringAsFixed(2));

  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  static String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  static String _dateKey(DateTime d) =>
      '${_monthKey(d)}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _month(Object? value) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch('$value');
    final month = int.tryParse(match?.group(2) ?? '') ?? 0;
    if (match == null || month < 1 || month > 12) {
      throw const FormatException('Bulan harus berformat YYYY-MM');
    }
    return DateTime(int.parse(match.group(1)!), month);
  }

  static DateTime _date(Object? value) {
    final text = '$value';
    final parsed = DateTime.tryParse(text);
    // DateTime.parse rolls 2026-02-31 over to March, so compare back.
    if (parsed == null || _dateKey(parsed) != text) {
      throw const FormatException('Tanggal harus berformat YYYY-MM-DD');
    }
    return parsed;
  }
}

/// Lookup of category names and wallet currencies, plus the names to hide.
class _Names {
  final Map<String, String> custom;
  final Map<String, String> currencies;
  final RegExp? _people;
  const _Names(this.custom, this.currencies, this._people);

  static Future<_Names> load(DatabaseService db) async {
    final List<CustomCategoryModel> categories = await db
        .getAllCustomCategories();
    final List<WalletModel> wallets = await db.getAllWallets();
    final people =
        {for (final d in await db.getAllDebts()) d.personName.trim()}
            .where((name) => name.isNotEmpty)
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length)); // Longest name first.
    return _Names(
      {for (final c in categories) c.id: c.name},
      {for (final w in wallets) w.id: w.currencyCode},
      people.isEmpty
          ? null
          : RegExp(
              '(?<![\\p{L}\\p{N}])(?:${people.map(RegExp.escape).join('|')})(?![\\p{L}\\p{N}])',
              caseSensitive: false,
              unicode: true,
            ),
    );
  }

  // The app titles debt payments "Bayar Hutang: <name>". Matching the prefix
  // also covers debts that have been deleted since.
  static final _debtTitle = RegExp(
    r'(Bayar Hutang|Terima Piutang)\s*:.*',
    caseSensitive: false,
    dotAll: true,
  );

  /// Removes the names of people on debts from user-written text.
  String clean(String text) {
    final result = text.replaceAllMapped(_debtTitle, (m) => m[1]!);
    final people = _people;
    return people == null ? result : result.replaceAll(people, '[nama]');
  }

  String category(TransactionModel t) =>
      clean(custom[t.customCategoryId] ?? t.category.label);

  String currency(TransactionModel t) => currencies[t.walletId] ?? 'IDR';
}
