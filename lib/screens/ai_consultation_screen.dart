import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../providers/ai_consultation_provider.dart';
import '../services/gemini_service.dart';
import 'ai_settings_screen.dart';

/// Chat with the AI about the user's own finances.
class AiConsultationScreen extends StatefulWidget {
  const AiConsultationScreen({super.key});

  @override
  State<AiConsultationScreen> createState() => _AiConsultationScreenState();
}

class _AiConsultationScreenState extends State<AiConsultationScreen> {
  static const _suggestions = [
    (Icons.pie_chart_outline_rounded, 'Ke mana uangku paling banyak pergi bulan ini?'),
    (Icons.savings_outlined, 'Berapa yang bisa kutabung bulan depan?'),
    (Icons.receipt_long_rounded, 'Tagihan atau langganan mana yang bisa dikurangi?'),
  ];

  final _inputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AiConsultationProvider>().load();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AiSettingsScreen(openedFromChat: true),
      ),
    );
  }

  Future<void> _send(String text) async {
    final provider = context.read<AiConsultationProvider>();
    if (text.trim().isEmpty || provider.isSending) return;
    if (!provider.hasConsent) {
      final agreed = await showDialog<bool>(
        context: context,
        builder: (_) => const _ConsentDialog(),
      );
      if (agreed != true) return;
      await provider.giveConsent();
    }
    _inputController.clear();
    await provider.send(text);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AiConsultationProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsultasi AI'),
        actions: [
          if (provider.messages.isNotEmpty)
            IconButton(
              tooltip: 'Percakapan baru',
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: provider.startNewConversation,
            ),
          IconButton(
            tooltip: 'Pengaturan AI',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: !provider.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : !provider.hasApiKey
          ? _NotConnected(onConnect: _openSettings)
          : Column(
              children: [
                Expanded(
                  child: provider.messages.isEmpty
                      ? _buildStart()
                      : _buildConversation(provider),
                ),
                _buildInput(provider),
              ],
            ),
    );
  }

  Widget _buildStart() {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Apa yang ingin kamu tanyakan?', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'AI menjawab berdasarkan catatan keuanganmu di MyDuit.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        for (final (icon, question) in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: Icon(icon, color: theme.colorScheme.primary),
                title: Text(question, style: const TextStyle(fontSize: 14)),
                trailing: const Icon(Icons.arrow_forward_rounded, size: 20),
                onTap: () => _send(question),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pertanyaan dan data keuangan yang diperlukan dikirim ke Google.',
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildConversation(AiConsultationProvider provider) {
    final messages = provider.messages;
    final error = provider.error;
    // Reversed, so the list stays at the newest message as it grows.
    final items = <Widget>[
      for (var i = 0; i < messages.length; i++)
        messages[i].isUser
            ? _QuestionBubble(messages[i].text)
            : _AnswerCard(
                message: messages[i],
                onRegenerate: i == messages.length - 1 && !provider.isSending
                    ? provider.regenerate
                    : null,
              ),
      if (provider.isSending) _ActivityBubble(provider.activity ?? ''),
      if (error != null)
        _ErrorCard(
          error: error,
          onRetry: provider.retry,
          onOpenSettings: _openSettings,
        ),
    ].reversed.toList();

    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => items[i],
    );
  }

  Widget _buildInput(AiConsultationProvider provider) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardTheme.color,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Tulis pertanyaan',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Kirim',
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded),
                    onPressed: provider.isSending
                        ? null
                        : () => _send(_inputController.text),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Jawaban AI bisa keliru. Periksa lagi sebelum memutuskan.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotConnected extends StatelessWidget {
  final VoidCallback onConnect;
  const _NotConnected({required this.onConnect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.forum_rounded, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Hubungkan dulu ke Google AI Studio',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Konsultasi AI memakai API key milikmu sendiri.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onConnect,
              child: const Text('Atur API key'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsentDialog extends StatelessWidget {
  const _ConsentDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Data keuanganmu dikirim ke Google'),
      content: const SingleChildScrollView(
        child: Text(
          'Untuk menjawab, AI membaca catatanmu dan mengirim yang diperlukan ke Gemini milik Google. Itu bisa mencakup saldo dan nama dompet, transaksi (judul, jumlah, tanggal, kategori, tag), anggaran, tabungan, aset, langganan, serta jumlah hutang.\n\n'
          'Nama orang di daftar hutang dan catatan transaksi tidak dikirim.\n\n'
          'Kalau key-mu memakai kuota gratis, Google boleh memakai isi percakapan untuk mengembangkan produknya, dan peninjau manusia bisa membacanya. Google meminta agar data pribadi atau rahasia tidak dikirim lewat kuota gratis. Dengan project berbayar, isi percakapan tidak dipakai untuk itu.\n\n'
          'Gemini API hanya untuk pengguna berusia 18 tahun ke atas.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Setuju dan kirim'),
        ),
      ],
    );
  }
}

class _QuestionBubble extends StatelessWidget {
  final String text;
  const _QuestionBubble(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(text, style: TextStyle(color: scheme.onPrimary, height: 1.4)),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  final AiChatMessage message;
  final VoidCallback? onRegenerate;
  const _AnswerCard({required this.message, this.onRegenerate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText.rich(
              TextSpan(children: aiTextSpans(message.text)),
              style: TextStyle(color: theme.colorScheme.onSurface, height: 1.5),
            ),
            if (message.dataRead.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Data yang dibaca: ${message.dataRead.join(', ')}',
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
              ),
            ],
            Wrap(
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin'),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: message.text.replaceAll('**', '')),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Jawaban disalin'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                if (onRegenerate != null)
                  TextButton.icon(
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Jawab ulang'),
                    onPressed: onRegenerate,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The two bits of Markdown the AI is told to use: **bold** and "- " lists.
@visibleForTesting
List<TextSpan> aiTextSpans(String text) {
  final withBullets = text.replaceAllMapped(
    RegExp(r'^(\s*)[-*]\s+', multiLine: true),
    (m) => '${m[1]}•  ',
  );
  final spans = <TextSpan>[];
  var end = 0;
  for (final match in RegExp(r'\*\*(.+?)\*\*').allMatches(withBullets)) {
    if (match.start > end) {
      spans.add(TextSpan(text: withBullets.substring(end, match.start)));
    }
    spans.add(
      TextSpan(
        text: match[1],
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    end = match.end;
  }
  if (end < withBullets.length) {
    spans.add(TextSpan(text: withBullets.substring(end)));
  }
  return spans;
}

class _ActivityBubble extends StatelessWidget {
  final String text;
  const _ActivityBubble(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final GeminiException error;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  const _ErrorCard({
    required this.error,
    required this.onRetry,
    required this.onOpenSettings,
  });

  /// Label of the settings button, or null when settings can't fix the error.
  String? get _settingsLabel => switch (error.type) {
    GeminiErrorType.invalidKey ||
    GeminiErrorType.permission ||
    GeminiErrorType.billing => 'Periksa API key',
    GeminiErrorType.quota || GeminiErrorType.modelNotFound => 'Ganti model',
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsLabel = _settingsLabel;
    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.expense),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pertanyaan belum terjawab',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(error.message, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
                if (settingsLabel != null)
                  FilledButton.tonal(
                    onPressed: onOpenSettings,
                    child: Text(settingsLabel),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
