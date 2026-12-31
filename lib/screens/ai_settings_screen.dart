import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../providers/ai_consultation_provider.dart';
import '../services/gemini_service.dart';
import 'ai_consultation_screen.dart';

/// Google AI Studio API key and model for the AI consultation.
class AiSettingsScreen extends StatefulWidget {
  /// True when opened from the chat, so "Mulai konsultasi" goes back to it.
  final bool openedFromChat;

  const AiSettingsScreen({super.key, this.openedFromChat = false});

  @override
  State<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  final _keyController = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;
  bool _isReplacing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    context.read<AiConsultationProvider>().load();
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _openAiStudio() async {
    try {
      await launchUrl(
        Uri.parse('https://aistudio.google.com/apikey'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buka aistudio.google.com/apikey di browser.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty && mounted) {
      setState(() {
        _keyController.text = text;
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    if (_keyController.text.trim().isEmpty) {
      setState(() => _error = 'Tempel API key dulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    String? error;
    try {
      await context.read<AiConsultationProvider>().saveApiKey(
        _keyController.text,
      );
    } on GeminiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'API key tidak bisa disimpan di perangkat ini.';
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _error = error;
      if (error == null) {
        _keyController.clear();
        _isReplacing = false;
        _obscure = true;
      }
    });
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus API key?'),
        content: const Text(
          'Key dihapus dari ponsel ini dan percakapan yang sedang terbuka ditutup. Key-nya sendiri tetap aktif di Google AI Studio sampai kamu hapus di sana.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AiConsultationProvider>().deleteApiKey();
    } catch (_) {
      if (mounted) setState(() => _error = 'API key gagal dihapus. Coba lagi.');
    }
  }

  void _startConsultation() {
    if (widget.openedFromChat) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AiConsultationScreen()),
      );
    }
  }

  Future<void> _enterCustomModel() async {
    final provider = context.read<AiConsultationProvider>();
    final id = await showDialog<String>(
      context: context,
      builder: (_) => _CustomModelDialog(initial: provider.model),
    );
    if (id != null) await provider.setModel(id);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AiConsultationProvider>();
    final showForm = !provider.hasApiKey || _isReplacing;

    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi AI')),
      body: !provider.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                if (showForm) ..._buildForm(provider) else ..._buildConnected(provider),
                const SizedBox(height: 20),
                const _PrivacyNote(),
                if (provider.hasApiKey) ...[
                  const SizedBox(height: 24),
                  ..._buildModelPicker(provider),
                ],
              ],
            ),
    );
  }

  List<Widget> _buildForm(AiConsultationProvider provider) {
    final theme = Theme.of(context);
    return [
      Text('Hubungkan Google AI Studio', style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(
        'Konsultasi AI memakai API key milikmu sendiri.',
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 20),
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Step(1, 'Buka Google AI Studio dan masuk.'),
            const _Step(2, 'Buat API key, lalu salin.'),
            const _Step(3, 'Tempel di kolom di bawah.'),
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              onPressed: _openAiStudio,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Buka Google AI Studio'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Text('API key', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      TextField(
        controller: _keyController,
        obscureText: _obscure,
        enabled: !_isSaving,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.visiblePassword,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          hintText: 'Tempel API key di sini',
          prefixIcon: const Icon(Icons.key_rounded),
          errorText: _error,
          errorMaxLines: 4,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: _obscure ? 'Tampilkan' : 'Sembunyikan',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              IconButton(
                tooltip: 'Tempel',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _isSaving ? null : _paste,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _isSaving ? null : _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Tes dan simpan'),
      ),
      if (_isReplacing)
        TextButton(
          onPressed: _isSaving
              ? null
              : () => setState(() {
                  _isReplacing = false;
                  _error = null;
                  _keyController.clear();
                }),
          child: const Text('Batal'),
        ),
    ];
  }

  List<Widget> _buildConnected(AiConsultationProvider provider) {
    final theme = Theme.of(context);
    return [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Konsultasi AI siap dipakai',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'API key ${provider.maskedKey}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _startConsultation,
              icon: const Icon(Icons.forum_rounded, size: 20),
              label: const Text('Mulai konsultasi'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.tonal(
        onPressed: () => setState(() => _isReplacing = true),
        child: const Text('Ganti API key'),
      ),
      TextButton(
        onPressed: _delete,
        style: TextButton.styleFrom(foregroundColor: AppColors.expense),
        child: const Text('Hapus API key'),
      ),
      if (_error != null)
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.expense),
        ),
    ];
  }

  List<Widget> _buildModelPicker(AiConsultationProvider provider) {
    final theme = Theme.of(context);
    final isCustom = !AiConsultationProvider.modelOptions.any(
      (o) => o.id == provider.model,
    );

    Widget option({
      required String title,
      required String subtitle,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle, style: theme.textTheme.bodyMedium),
        trailing: selected
            ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary)
            : null,
        onTap: onTap,
      );
    }

    return [
      Text('Model AI', style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(
        'Mengganti model memulai percakapan baru.',
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 8),
      _Card(
        child: Column(
          children: [
            for (final o in AiConsultationProvider.modelOptions)
              option(
                title: o.label,
                subtitle: o.description,
                selected: o.id == provider.model,
                onTap: () => provider.setModel(o.id),
              ),
            option(
              title: 'Model lain',
              subtitle: isCustom ? provider.model : 'Ketik ID model Gemini',
              selected: isCustom,
              onTap: _enterCustomModel,
            ),
          ],
        ),
      ),
    ];
  }
}

class _CustomModelDialog extends StatefulWidget {
  final String initial;
  const _CustomModelDialog({required this.initial});

  @override
  State<_CustomModelDialog> createState() => _CustomModelDialogState();
}

class _CustomModelDialogState extends State<_CustomModelDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _isInvalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (AiConsultationProvider.isValidModelId(_controller.text)) {
      Navigator.pop(context, _controller.text.trim());
    } else {
      setState(() => _isInvalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ID model Gemini'),
      content: TextField(
        controller: _controller,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: 'gemini-…',
          errorText: _isInvalid
              ? 'Pakai huruf kecil, angka, titik, dan tanda hubung.'
              : null,
          errorMaxLines: 2,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _submit, child: const Text('Pakai')),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    // Material, not a coloured Container, so ListTile ink stays visible.
    return Material(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(20),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;
  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: theme.colorScheme.secondary,
            child: Text(
              '$number',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'API key disimpan terenkripsi di ponsel ini dan tidak ikut backup. Saat kamu bertanya, pertanyaan dan data keuangan yang diperlukan dikirim ke Google.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
