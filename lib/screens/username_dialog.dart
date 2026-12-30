import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../services/league_service.dart';

class UsernameDialog extends StatefulWidget {
  final LeagueService? league;
  const UsernameDialog({super.key, this.league});

  @override
  State<UsernameDialog> createState() => _UsernameDialogState();
}

class _UsernameDialogState extends State<UsernameDialog> {
  final controller = TextEditingController();
  late final service = widget.league ?? LeagueService();
  bool loading = true, saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final name = await service.username();
      if (mounted) controller.text = name ?? '';
    } catch (e) {
      if (mounted) error = studioError(e, isEn: context.l10n.isEn);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (saving || loading) return;
    final l = context.l10n;
    final name = controller.text.trim();
    if (!RegExp(r'^[A-Za-zÇĞİÖŞÜçğıöşü0-9_]{3,20}$').hasMatch(name)) {
      setState(
        () => error = l.t(
          '3–20 harf, rakam veya alt çizgi kullan.',
          'Use 3–20 letters, digits, or underscores.',
        ),
      );
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await service.saveUsername(name);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = studioError(e, isEn: l.isEn);
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l.t('Sıralama kullanıcı adı', 'Leaderboard username')),
      content: loading
          ? const LinearProgressIndicator()
          : TextField(
              controller: controller,
              enabled: !saving,
              maxLength: 20,
              autocorrect: false,
              onSubmitted: (_) => save(),
              decoration: InputDecoration(
                labelText: l.t('Kullanıcı adı', 'Username'),
                helperText: l.t(
                  'Bu ad tüm oyunculara görünür.',
                  'Visible to all players.',
                ),
                errorText: error,
                errorMaxLines: 3,
              ),
            ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(l.t('Vazgeç', 'Cancel')),
        ),
        FilledButton(
          onPressed: loading || saving ? null : save,
          child: Text(
            saving ? l.t('Kaydediliyor…', 'Saving…') : l.t('Kaydet', 'Save'),
          ),
        ),
      ],
    );
  }
}
