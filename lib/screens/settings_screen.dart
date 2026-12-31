import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../utils/formatters.dart';
import '../providers/theme_provider.dart';
import '../providers/ai_consultation_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/app_lock_provider.dart';
import '../providers/custom_category_provider.dart';
import '../services/export_service.dart';
import '../providers/currency_provider.dart';
import '../services/pdf_export_service.dart';
import '../services/notification_service.dart';
import '../services/database_service.dart';
import '../providers/debt_provider.dart';
import '../providers/savings_provider.dart';
import '../providers/subscription_provider.dart';
import '../providers/asset_provider.dart';
import '../providers/split_bill_provider.dart';
import '../providers/wallet_provider.dart';
import 'budget_screen.dart';
import 'wallet_screen.dart';
import 'recurring_transactions_screen.dart';
import 'savings_goals_screen.dart';
import 'debt_screen.dart';
import 'pin_lock_screen.dart';
import 'custom_categories_screen.dart';
import 'backup_screen.dart';
import 'split_bill_screen.dart';
import 'financial_health_screen.dart';
import 'data_migration_screen.dart';
import 'financial_calendar_screen.dart';
import 'subscription_screen.dart';
import 'net_worth_screen.dart';
import 'financial_advisor_screen.dart';
import 'financial_calculator_screen.dart';
import 'badges_screen.dart';
import 'monthly_recap_screen.dart';
import 'quick_templates_screen.dart';
import 'ai_consultation_screen.dart';
import 'ai_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeProvider = context.watch<ThemeProvider>();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Pengaturan', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 24),

          // Features — grouped by purpose so the long flat list is scannable
          _SectionHeader(title: 'Pencatatan & Transaksi'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.account_balance_wallet_rounded,
                title: 'Dompet',
                subtitle: 'Kelola dompet & transfer',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletScreen()),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.pie_chart_outline_rounded,
                title: 'Anggaran',
                subtitle: 'Atur batas pengeluaran per kategori',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BudgetScreen()),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.repeat_rounded,
                title: 'Transaksi Berulang',
                subtitle: 'Otomatiskan tagihan & pemasukan',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RecurringTransactionsScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.category_rounded,
                title: 'Kategori Kustom',
                subtitle: 'Buat kategori sesuai kebutuhanmu',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CustomCategoriesScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.call_split_rounded,
                title: 'Bagi Tagihan (Split Bill)',
                subtitle: 'Patungan acara & pembagian rata/custom',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SplitBillScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.bolt_rounded,
                title: 'Catat Cepat',
                subtitle: 'Atur pintasan & template transaksi cepat',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const QuickTemplatesScreen(),
                    ),
                  );
                },
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          _SectionHeader(title: 'Analisis & Laporan'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.health_and_safety_outlined,
                title: 'Kesehatan Finansial',
                subtitle: 'Analisis skor 50/30/20 & proyeksi saldo',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FinancialHealthScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.account_balance_rounded,
                title: 'Kekayaan Bersih (Net Worth)',
                subtitle: 'Portofolio aset investasi, kas & kewajiban',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NetWorthScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.calendar_month_rounded,
                title: 'Kalender Finansial & Heatmap',
                subtitle: 'Peta intensitas belanja & tanggal jatuh tempo',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FinancialCalendarScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.auto_awesome_motion_rounded,
                title: 'Kilas Balik Finansial (Recap)',
                subtitle: 'Infografis performa keuangan bulanan',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MonthlyRecapScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.emoji_events_outlined,
                title: 'Pencapaian & Streak',
                subtitle: 'Pelacak konsistensi & koleksi medali',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BadgesScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.auto_awesome_rounded,
                title: 'AI Financial Advisor',
                subtitle: 'Deteksi anomali belanja & insight cerdas',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FinancialAdvisorScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.forum_rounded,
                title: 'Konsultasi AI',
                subtitle: 'Tanya apa saja soal keuanganmu',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AiConsultationScreen(),
                    ),
                  );
                },
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          _SectionHeader(title: 'Perencanaan'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.savings_rounded,
                title: 'Tujuan Tabungan',
                subtitle: 'Menabung untuk impianmu',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SavingsGoalsScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.receipt_long_rounded,
                title: 'Hutang & Piutang',
                subtitle: 'Catat & lacak hutang piutang',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DebtScreen()),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.subscriptions_rounded,
                title: 'Langganan & Beban Tetap',
                subtitle: 'Pantau tagihan rutin & rasio biaya tetap',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  );
                },
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          _SectionHeader(title: 'Alat Bantu'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.calculate_rounded,
                title: 'Kalkulator Finansial',
                subtitle: 'Simulasi mandiri — bunga majemuk, KPR, dana darurat & FIRE',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FinancialCalculatorScreen(),
                    ),
                  );
                },
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          _SectionHeader(title: 'Data & Backup'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.file_download_outlined,
                title: 'Ekspor Data',
                subtitle: 'Bagikan laporan keuangan (CSV/PDF)',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () => _showExportDialog(context),
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.file_upload_outlined,
                title: 'Impor Mutasi Bank & CSV',
                subtitle: 'BCA, Mandiri, BRI & Universal CSV',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DataMigrationScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.cloud_rounded,
                title: 'Backup & Restore',
                subtitle: 'Simpan data ke Google Drive',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BackupScreen()),
                  );
                },
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.cleaning_services_rounded,
                title: 'Reset Data Selektif',
                subtitle: 'Hapus modul tertentu tanpa merusak setelan',
                trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                onTap: () => _showSelectiveResetDialog(context),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          _SectionHeader(title: 'Konsultasi AI'),
          const SizedBox(height: 12),
          _SettingsCard(
            isDark: isDark,
            children: [
              Consumer<AiConsultationProvider>(
                builder: (context, ai, _) => _SettingsTile(
                  icon: Icons.key_rounded,
                  title: 'API Key Google AI Studio',
                  subtitle: ai.hasApiKey
                      ? 'Terhubung · ${ai.modelLabel}'
                      : 'Belum diisi',
                  trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AiSettingsScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          // Appearance section
          _SectionHeader(title: 'Tampilan'),
          const SizedBox(height: 12),
          _SettingsCard(
                isDark: isDark,
                children: [
                  _SettingsTile(
                    icon: Icons.dark_mode_rounded,
                    title: 'Mode Tema',
                    subtitle: _getThemeModeLabel(themeProvider.themeMode) +
                        (themeProvider.themeMode == ThemeMode.dark && themeProvider.isAmoledMode
                            ? ' · AMOLED'
                            : ''),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                    onTap: () => _showThemeModePicker(context),
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.color_lens_outlined,
                    title: 'Aksen Warna Aplikasi',
                    subtitle: themeProvider.accentColor.label,
                    trailing: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isDark
                            ? themeProvider.accentColor.darkColor
                            : themeProvider.accentColor.lightColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    onTap: () => _showAccentColorPicker(context),
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.visibility_outlined,
                    title: 'Mode Privasi (Sensor Saldo)',
                    subtitle: themeProvider.isPrivacyMode
                        ? 'Saldo disamarkan (Rp ••••••••)'
                        : 'Saldo ditampilkan normal',
                    trailing: Switch.adaptive(
                      value: themeProvider.isPrivacyMode,
                      onChanged: (_) => themeProvider.togglePrivacyMode(),
                      activeTrackColor: isDark
                          ? AppColors.primaryDark
                          : AppColors.primaryLight,
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.vibration_rounded,
                    title: 'Umpan Balik Haptik (Getar)',
                    subtitle: themeProvider.isHapticsEnabled
                        ? 'Getar halus saat tap & simpan data'
                        : 'Getar dinonaktifkan',
                    trailing: Switch.adaptive(
                      value: themeProvider.isHapticsEnabled,
                      onChanged: (_) => themeProvider.toggleHaptics(),
                      activeTrackColor: isDark
                          ? AppColors.primaryDark
                          : AppColors.primaryLight,
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _CurrencyFormatTile(isDark: isDark),
                  const Divider(height: 1, indent: 56),
                  _BaseCurrencyTile(isDark: isDark),
                  const Divider(height: 1, indent: 56),
                  _FontSizeTile(isDark: isDark),
                ],
              )
              .animate()
              .fadeIn(delay: 100.ms, duration: 400.ms)
              .slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          // Notifications section
          _SectionHeader(title: 'Notifikasi'),
          const SizedBox(height: 12),
          _NotificationCard(isDark: isDark)
              .animate()
              .fadeIn(delay: 120.ms, duration: 400.ms)
              .slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          // Security section
          _SectionHeader(title: 'Keamanan'),
          const SizedBox(height: 12),
          Builder(
                builder: (context) {
                  final lockProvider = context.watch<AppLockProvider>();
                  return _SettingsCard(
                    isDark: isDark,
                    children: [
                      _SettingsTile(
                        icon: Icons.lock_rounded,
                        title: 'Kunci PIN',
                        subtitle: lockProvider.isLockEnabled
                            ? 'Aktif'
                            : 'Lindungi data keuanganmu',
                        trailing: Switch.adaptive(
                          value: lockProvider.isLockEnabled,
                          onChanged: (val) async {
                            if (val) {
                              await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PinLockScreen(isSetup: true),
                                ),
                              );
                            } else {
                              lockProvider.removePin();
                            }
                          },
                          activeTrackColor: isDark
                              ? AppColors.primaryDark
                              : AppColors.primaryLight,
                        ),
                      ),
                      if (lockProvider.isLockEnabled) ...[
                        const Divider(height: 1, indent: 56),
                        _SettingsTile(
                          icon: Icons.fingerprint_rounded,
                          title: 'Sidik Jari',
                          subtitle: lockProvider.isFingerprintEnabled
                              ? 'Aktif'
                              : lockProvider.isFingerprintAvailable
                              ? 'Buka kunci dengan sidik jari'
                              : 'Perangkat tidak mendukung',
                          trailing: Switch.adaptive(
                            value: lockProvider.isFingerprintEnabled,
                            onChanged: lockProvider.canEnableFingerprint
                                ? (val) async {
                                    if (val) {
                                      // Verify PIN first before enabling fingerprint
                                      final verified =
                                          await Navigator.push<bool>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const PinLockScreen(),
                                            ),
                                          );
                                      if (verified == true && context.mounted) {
                                        await lockProvider
                                            .setFingerprintEnabled(true);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: const Text(
                                                'Sidik jari berhasil diaktifkan 🔓',
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    } else {
                                      await lockProvider.setFingerprintEnabled(
                                        false,
                                      );
                                    }
                                  }
                                : null,
                            activeTrackColor: isDark
                                ? AppColors.primaryDark
                                : AppColors.primaryLight,
                          ),
                        ),
                        const Divider(height: 1, indent: 56),
                        _SettingsTile(
                          icon: Icons.password_rounded,
                          title: 'Ubah PIN',
                          subtitle: 'Ganti PIN saat ini',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                          ),
                          onTap: () async {
                            // First verify current PIN
                            final verified = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PinLockScreen(),
                              ),
                            );
                            if (verified == true && context.mounted) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PinLockScreen(isSetup: true),
                                ),
                              );
                            }
                          },
                        ),
                        const Divider(height: 1, indent: 56),
                        _SettingsTile(
                          icon: Icons.timer_outlined,
                          title: 'Kunci Otomatis',
                          subtitle: _getTimeoutLabel(lockProvider.lockTimeoutSeconds),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                          ),
                          onTap: () => _showLockTimeoutDialog(context, lockProvider),
                        ),
                      ],
                    ],
                  );
                },
              )
              .animate()
              .fadeIn(delay: 150.ms, duration: 400.ms)
              .slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          // About section
          _SectionHeader(title: 'Tentang'),
          const SizedBox(height: 12),
          _SettingsCard(
                isDark: isDark,
                children: [
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    title: 'MyDuit',
                    subtitle: 'Versi 1.0.0',
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.person_rounded,
                    title: 'Developer',
                    subtitle: 'Muhamad Fauzaan',
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.open_in_new_rounded,
                    title: 'GitHub',
                    subtitle: 'github.com/fauzaro01',
                    trailing: const Icon(Icons.chevron_right_rounded, size: 22),
                    onTap: () => _launchUrl('https://github.com/fauzaro01'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.code_rounded,
                    title: 'Dibuat dengan',
                    subtitle: 'Flutter & ❤️',
                  ),
                ],
              )
              .animate()
              .fadeIn(delay: 200.ms, duration: 400.ms)
              .slideY(begin: 0.05, end: 0),

          const SizedBox(height: 24),

          // Tips
          Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color:
                      (isDark ? AppColors.primaryDark : AppColors.primaryLight)
                          .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color:
                            (isDark
                                    ? AppColors.primaryDark
                                    : AppColors.primaryLight)
                                .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        color: isDark
                            ? AppColors.primaryDark
                            : AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tips 💡', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Geser transaksi ke kiri untuk menghapusnya dengan cepat!',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(delay: 300.ms, duration: 400.ms)
              .slideY(begin: 0.05, end: 0),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final provider = context.read<TransactionProvider>();
    final customCatProvider =
        Provider.of<CustomCategoryProvider?>(context, listen: false);
    final transactions = provider.transactions;

    final customCategoryNames = <String, String>{
      for (final c in customCatProvider?.categories ?? []) c.id: c.name,
    };

    if (transactions.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Tidak ada transaksi untuk diekspor.'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.paddingOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ekspor Data', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '${transactions.length} transaksi',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.income.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.table_chart_rounded,
                  color: AppColors.income,
                ),
              ),
              title: const Text('Export CSV'),
              subtitle: const Text('Spreadsheet sederhana'),
              trailing: const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  await ExportService.shareExport(
                    transactions,
                    year: provider.selectedYear,
                    month: provider.selectedMonth,
                    customCategoryNames: customCategoryNames,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
                  }
                }
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.expense.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppColors.expense,
                ),
              ),
              title: const Text('Export PDF'),
              subtitle: const Text('Laporan lengkap profesional'),
              trailing: const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  await PdfExportService.exportAndShare(
                    transactions,
                    year: provider.selectedYear,
                    month: provider.selectedMonth,
                    totalIncome: provider.totalIncome,
                    totalExpense: provider.totalExpense,
                    expenseCategoryTotals: provider.expenseCategoryTotals,
                    expenseCustomTotals: provider.expenseCustomTotals,
                    customCategoryNames: customCategoryNames,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
                  }
                }
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      (isDark ? AppColors.primaryDark : AppColors.primaryLight)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.print_rounded,
                  color: isDark
                      ? AppColors.primaryDark
                      : AppColors.primaryLight,
                ),
              ),
              title: const Text('Cetak PDF'),
              subtitle: const Text('Print langsung'),
              trailing: const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  await PdfExportService.printReport(
                    transactions,
                    year: provider.selectedYear,
                    month: provider.selectedMonth,
                    totalIncome: provider.totalIncome,
                    totalExpense: provider.totalExpense,
                    expenseCategoryTotals: provider.expenseCategoryTotals,
                    expenseCustomTotals: provider.expenseCustomTotals,
                    customCategoryNames: customCategoryNames,
                  );
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
                  }
                }
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  String _getThemeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Mengikuti sistem';
      case ThemeMode.light:
        return 'Mode terang';
      case ThemeMode.dark:
        return 'Mode gelap';
    }
  }

  String _getTimeoutLabel(int seconds) {
    switch (seconds) {
      case 0:
        return 'Langsung saat keluar';
      case 60:
        return 'Setelah 1 menit';
      case 300:
        return 'Setelah 5 menit';
      case 900:
        return 'Setelah 15 menit';
      default:
        return '$seconds detik';
    }
  }

  void _showAccentColorPicker(BuildContext context) {
    final themeProvider = context.read<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.primaryDark : AppColors.primaryLight).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.color_lens_rounded,
                        color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Pilih Aksen Warna',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...AppAccentColor.values.map((accent) {
                  final isSelected = themeProvider.accentColor == accent;
                  final accentColor = isDark ? accent.darkColor : accent.lightColor;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                          : null,
                    ),
                    title: Text(
                      accent.label,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? accentColor : null,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: accentColor)
                        : null,
                    onTap: () {
                      themeProvider.setAccentColor(accent);
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showThemeModePicker(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) {
                Widget modeOption({
                  required IconData icon,
                  required String label,
                  required ThemeMode mode,
                }) {
                  final isSelected = themeProvider.themeMode == mode;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.primaryDark : AppColors.primaryLight)
                            .withValues(alpha: isSelected ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                      ),
                    ),
                    title: Text(
                      label,
                      style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: AppColors.income)
                        : null,
                    onTap: () {
                      themeProvider.setThemeMode(mode);
                      Navigator.pop(ctx);
                    },
                  );
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.primaryDark : AppColors.primaryLight)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.dark_mode_rounded,
                            color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('Pilih Mode Tema', style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                    const SizedBox(height: 16),
                    modeOption(
                      icon: Icons.light_mode_rounded,
                      label: 'Terang',
                      mode: ThemeMode.light,
                    ),
                    modeOption(
                      icon: Icons.dark_mode_rounded,
                      label: 'Gelap',
                      mode: ThemeMode.dark,
                    ),
                    if (themeProvider.themeMode == ThemeMode.dark)
                      Padding(
                        padding: const EdgeInsets.only(left: 44, right: 8),
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: const Text('AMOLED Pure Black', style: TextStyle(fontSize: 13)),
                          value: themeProvider.isAmoledMode,
                          onChanged: (_) => themeProvider.toggleAmoledMode(),
                          activeThumbColor: AppColors.primaryDark,
                        ),
                      ),
                    modeOption(
                      icon: Icons.brightness_auto_rounded,
                      label: 'Sistem',
                      mode: ThemeMode.system,
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showLockTimeoutDialog(BuildContext context, AppLockProvider lockProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kunci Otomatis'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _timeoutOption(ctx, lockProvider, 0, 'Langsung saat keluar'),
            _timeoutOption(ctx, lockProvider, 60, 'Setelah 1 menit'),
            _timeoutOption(ctx, lockProvider, 300, 'Setelah 5 menit'),
            _timeoutOption(ctx, lockProvider, 900, 'Setelah 15 menit'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  Widget _timeoutOption(
    BuildContext ctx,
    AppLockProvider lockProvider,
    int seconds,
    String label,
  ) {
    final isSelected = lockProvider.lockTimeoutSeconds == seconds;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check_rounded, color: AppColors.primaryLight)
          : null,
      onTap: () {
        lockProvider.setLockTimeout(seconds);
        Navigator.pop(ctx);
      },
    );
  }

  void _showSelectiveResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _SelectiveResetDialog(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;

  const _SettingsCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _CurrencyFormatTile extends StatefulWidget {
  final bool isDark;
  const _CurrencyFormatTile({required this.isDark});

  @override
  State<_CurrencyFormatTile> createState() => _CurrencyFormatTileState();
}

class _CurrencyFormatTileState extends State<_CurrencyFormatTile> {
  late NominalSeparator _separator;

  @override
  void initState() {
    super.initState();
    _separator = CurrencyInputService.separator;
  }

  String get _exampleText {
    switch (_separator) {
      case NominalSeparator.dot:
        return 'Seperti: 1.000, 12.000, 1.200.300';
      case NominalSeparator.comma:
        return 'Seperti: 1,000, 12,000, 1,200,300';
      case NominalSeparator.none:
        return 'Angka biasa tanpa pemisah';
    }
  }

  Future<void> _pickSeparator() async {
    final picked = await showModalBottomSheet<NominalSeparator>(
      context: context,
      backgroundColor: widget.isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _NominalSeparatorSheet(current: _separator, isDark: widget.isDark),
    );
    if (picked != null && picked != _separator) {
      await CurrencyInputService.setSeparator(picked);
      setState(() => _separator = picked);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Format nominal diperbarui'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: Icons.format_list_numbered_rounded,
      title: 'Format Input Nominal',
      subtitle: _exampleText,
      trailing: const Icon(Icons.chevron_right_rounded, size: 22),
      onTap: _pickSeparator,
    );
  }
}

class _NominalSeparatorSheet extends StatelessWidget {
  final NominalSeparator current;
  final bool isDark;
  const _NominalSeparatorSheet({required this.current, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    Widget option({
      required NominalSeparator value,
      required String label,
      required String example,
    }) {
      final isSelected = current == value;
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        title: Text(
          label,
          style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500),
        ),
        subtitle: Text(example, style: const TextStyle(fontSize: 12)),
        trailing: isSelected ? Icon(Icons.check_circle_rounded, color: AppColors.income) : null,
        onTap: () => Navigator.pop(context, value),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.format_list_numbered_rounded, color: accent),
                ),
                const SizedBox(width: 12),
                Text('Format Input Nominal', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 16),
            option(
              value: NominalSeparator.dot,
              label: 'Titik',
              example: '1.000  ·  12.000  ·  1.200.300',
            ),
            option(
              value: NominalSeparator.comma,
              label: 'Koma',
              example: '1,000  ·  12,000  ·  1,200,300',
            ),
            option(
              value: NominalSeparator.none,
              label: 'Tanpa Pemisah',
              example: '1000  ·  12000  ·  1200300',
            ),
            const SizedBox(height: 8),
            Text(
              'Tip: kamu juga bisa ketik singkatan seperti "5jt" atau "500rb" di kolom nominal mana pun.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatefulWidget {
  final bool isDark;
  const _NotificationCard({required this.isDark});

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard> {
  bool _enabled = false;
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await NotificationService.isEnabled();
    final time = await NotificationService.getScheduledTime();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _time = time;
      });
    }
  }

  Future<void> _toggleNotification(bool value) async {
    if (value) {
      final granted = await NotificationService.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Izin notifikasi ditolak'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
        return;
      }
      await NotificationService.enable(hour: _time.hour, minute: _time.minute);
    } else {
      await NotificationService.disable();
    }
    setState(() => _enabled = value);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) {
      setState(() => _time = picked);
      if (_enabled) {
        await NotificationService.updateTime(picked.hour, picked.minute);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      isDark: widget.isDark,
      children: [
        _SettingsTile(
          icon: Icons.notifications_rounded,
          title: 'Pengingat Harian',
          subtitle: _enabled
              ? 'Aktif pukul ${_time.format(context)}'
              : 'Ingatkan untuk mencatat keuangan',
          trailing: Switch.adaptive(
            value: _enabled,
            onChanged: _toggleNotification,
            activeTrackColor: widget.isDark
                ? AppColors.primaryDark
                : AppColors.primaryLight,
          ),
        ),
        if (_enabled) ...[
          const Divider(height: 1, indent: 56),
          _SettingsTile(
            icon: Icons.access_time_rounded,
            title: 'Waktu Pengingat',
            subtitle: _time.format(context),
            trailing: const Icon(Icons.chevron_right_rounded, size: 22),
            onTap: _pickTime,
          ),
        ],
      ],
    );
  }
}

class _BaseCurrencyTile extends StatelessWidget {
  final bool isDark;
  const _BaseCurrencyTile({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final currProvider = Provider.of<CurrencyProvider?>(context);
    final currentCode = currProvider?.baseCurrencyCode ?? 'IDR';
    final isStale = currProvider?.isRateStale ?? false;

    return _SettingsTile(
      icon: Icons.currency_exchange_rounded,
      title: 'Mata Uang Utama',
      subtitle: isStale
          ? '$currentCode - ${currProvider?.getSymbol(currentCode) ?? 'Rp'} ⚠️ (Kurs >24 jam)'
          : '$currentCode - ${currProvider?.getSymbol(currentCode) ?? 'Rp'}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isStale)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 18,
              ),
            ),
          const Icon(Icons.chevron_right_rounded, size: 22),
        ],
      ),
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (ctx) {
            final currencies = currProvider?.availableCurrencies ?? [];
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.primaryDark : AppColors.primaryLight).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.currency_exchange_rounded,
                            color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Pilih Mata Uang Utama',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...currencies.map((c) {
                      final isSelected = c.code == currentCode;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.cardAltDark : AppColors.cardAltLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            c.symbol,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        title: Text(
                          '${c.code} - ${c.name}',
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          c.code == 'IDR'
                              ? 'Basis nilai acuan'
                              : '1 ${c.code} ≈ ${CurrencyFormatter.format(c.rateToIdr)}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.income)
                            : null,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          currProvider?.setBaseCurrency(c.code);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FontSizeTile extends StatelessWidget {
  final bool isDark;
  const _FontSizeTile({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final currentScale = themeProvider.fontScale;

    String getScaleLabel(double scale) {
      if (scale <= 0.9) return 'Kecil (0.9x)';
      if (scale >= 1.15) return 'Besar (1.15x)';
      return 'Standar (1.0x)';
    }

    return _SettingsTile(
      icon: Icons.format_size_rounded,
      title: 'Ukuran Font Aplikasi',
      subtitle: getScaleLabel(currentScale),
      trailing: const Icon(Icons.chevron_right_rounded, size: 22),
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (ctx) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.primaryDark : AppColors.primaryLight).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.format_size_rounded,
                            color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Pilih Ukuran Font',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildOption(ctx, themeProvider, 0.9, 'Kecil (0.9x)', 'Teks lebih ringkas & padat'),
                    _buildOption(ctx, themeProvider, 1.0, 'Standar (1.0x)', 'Ukuran default'),
                    _buildOption(ctx, themeProvider, 1.15, 'Besar (1.15x)', 'Teks lebih besar & mudah dibaca'),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildOption(BuildContext ctx, ThemeProvider provider, double scale, String title, String subtitle) {
    final isSelected = (provider.fontScale - scale).abs() < 0.01;
    return ListTile(
      title: Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.income) : null,
      onTap: () {
        HapticFeedback.lightImpact();
        provider.setFontScale(scale);
        Navigator.pop(ctx);
      },
    );
  }
}

class _SelectiveResetDialog extends StatefulWidget {
  const _SelectiveResetDialog();

  @override
  State<_SelectiveResetDialog> createState() => _SelectiveResetDialogState();
}

class _SelectiveResetDialogState extends State<_SelectiveResetDialog> {
  bool _resetTransactions = false;
  bool _resetDebts = false;
  bool _resetSavings = false;
  bool _resetSubscriptions = false;
  bool _resetAssets = false;
  bool _resetSplitBills = false;
  bool _isProcessing = false;

  bool get _hasSelection =>
      _resetTransactions ||
      _resetDebts ||
      _resetSavings ||
      _resetSubscriptions ||
      _resetAssets ||
      _resetSplitBills;

  Future<void> _executeReset() async {
    if (!_hasSelection) return;

    setState(() => _isProcessing = true);
    final db = DatabaseService();

    try {
      if (_resetTransactions) {
        await db.clearTransactions();
        if (mounted) {
          final txProvider = context.read<TransactionProvider>();
          final walletProvider = context.read<WalletProvider>();
          await txProvider.loadData();
          await walletProvider.refreshBalances();
        }
      }
      if (_resetDebts) {
        await db.clearDebts();
        if (mounted) {
          final debtProvider = context.read<DebtProvider>();
          await debtProvider.loadDebts();
        }
      }
      if (_resetSavings) {
        await db.clearSavingsGoals();
        if (mounted) {
          final savingsProvider = context.read<SavingsProvider>();
          await savingsProvider.loadGoals();
        }
      }
      if (_resetSubscriptions) {
        await db.clearSubscriptions();
        if (mounted) {
          final subProvider = context.read<SubscriptionProvider>();
          await subProvider.loadSubscriptions();
        }
      }
      if (_resetAssets) {
        await db.clearAssets();
        if (mounted) {
          final assetProvider = context.read<AssetProvider>();
          await assetProvider.loadAssets();
        }
      }
      if (_resetSplitBills) {
        await db.clearSplitBills();
        if (mounted) {
          final splitProvider = context.read<SplitBillProvider>();
          await splitProvider.loadBills();
        }
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Data modul terpilih berhasil direset'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mereset: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
          SizedBox(width: 8),
          Text('Reset Data Selektif', style: TextStyle(fontSize: 18)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih modul yang ingin dikosongkan. Setelan akun, PIN, dan daftar dompet tetap aman.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            _buildCheckbox('Riwayat Transaksi & Mutasi', _resetTransactions, (v) => setState(() => _resetTransactions = v ?? false)),
            _buildCheckbox('Utang & Piutang', _resetDebts, (v) => setState(() => _resetDebts = v ?? false)),
            _buildCheckbox('Target Tabungan', _resetSavings, (v) => setState(() => _resetSavings = v ?? false)),
            _buildCheckbox('Langganan Berulang', _resetSubscriptions, (v) => setState(() => _resetSubscriptions = v ?? false)),
            _buildCheckbox('Portofolio Aset', _resetAssets, (v) => setState(() => _resetAssets = v ?? false)),
            _buildCheckbox('Split Bill', _resetSplitBills, (v) => setState(() => _resetSplitBills = v ?? false)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _hasSelection && !_isProcessing ? _executeReset : null,
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          child: _isProcessing
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Hapus Terpilih'),
        ),
      ],
    );
  }

  Widget _buildCheckbox(String title, bool value, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: _isProcessing ? null : onChanged,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}
