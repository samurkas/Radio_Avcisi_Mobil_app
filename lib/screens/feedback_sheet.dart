import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/app_strings.dart';
import '../services/league_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class FeedbackSheet extends StatefulWidget {
  final LeagueService? league;
  const FeedbackSheet({super.key, this.league});

  static Future<void> show(BuildContext context, {LeagueService? league}) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => FeedbackSheet(league: league),
    );
  }

  @override
  State<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<FeedbackSheet> {
  static const List<({String id, String tr, String en})> _categories = [
    (id: 'bug', tr: 'Hata', en: 'Bug'),
    (id: 'broken_stream', tr: 'Bozuk Yayın', en: 'Broken Stream'),
    (id: 'suggestion', tr: 'Öneri', en: 'Suggestion'),
    (id: 'other', tr: 'Diğer', en: 'Other'),
  ];

  final _controller = TextEditingController();
  late final _service = widget.league ?? LeagueService();
  String _category = 'bug';
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    final l = context.l10n;
    final message = _controller.text.trim();
    if (message.length < 5) {
      setState(
        () => _error = l.t(
          'Lütfen en az 5 karakter yaz.',
          'Please write at least 5 characters.',
        ),
      );
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      String appVersion = '';
      try {
        final info = await PackageInfo.fromPlatform();
        appVersion = '${info.version}+${info.buildNumber}';
      } catch (_) {
        appVersion = '';
      }
      final deviceInfo = kIsWeb
          ? 'web'
          : '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
      await _service.submitFeedback(
        category: _category,
        message: message,
        appVersion: appVersion,
        deviceInfo: deviceInfo,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Geri bildirimin gönderildi. Teşekkürler!',
                'Feedback sent. Thank you!',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = studioError(e, isEn: l.isEn);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.t('Beta Geri Bildirimi', 'Beta Feedback'), style: sectionTitle),
          const SizedBox(height: 6),
          Text(
            l.t(
              'Karşılaştığın sorunları, bozuk istasyonları veya fikirlerini paylaşabilirsin.',
              'Share issues, broken streams, or ideas to help improve Zonara.',
            ),
            style: TextStyle(color: z.textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in _categories)
                ChoiceChip(
                  label: Text(l.t(cat.tr, cat.en)),
                  selected: _category == cat.id,
                  onSelected: _sending
                      ? null
                      : (_) => setState(() => _category = cat.id),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            enabled: !_sending,
            maxLines: 4,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: l.t(
                'Ne oldu veya neyi geliştirebiliriz?',
                'What happened or how can we improve?',
              ),
              errorText: _error,
              filled: true,
              fillColor: z.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: z.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: z.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryAction(
            _sending
                ? l.t('Gönderiliyor…', 'Sending…')
                : l.t('Gönder', 'Send'),
            _sending ? null : _submit,
            icon: Icons.send_rounded,
          ),
        ],
      ),
    );
  }
}
