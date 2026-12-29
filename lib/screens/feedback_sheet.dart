import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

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
  static const List<({String id, String label})> _categories = [
    (id: 'bug', label: 'Hata'),
    (id: 'broken_stream', label: 'Bozuk Yayın'),
    (id: 'suggestion', label: 'Öneri'),
    (id: 'other', label: 'Diğer'),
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
    final message = _controller.text.trim();
    if (message.length < 5) {
      setState(() => _error = 'Lütfen en az 5 karakter yaz.');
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
          const SnackBar(
            content: Text('Geri bildirimin gönderildi. Teşekkürler!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = studioError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Beta Geri Bildirimi', style: sectionTitle),
          const SizedBox(height: 6),
          const Text(
            'Karşılaştığın sorunları, bozuk istasyonları veya fikirlerini paylaşabilirsin.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in _categories)
                ChoiceChip(
                  label: Text(cat.label),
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
              hintText: 'Ne oldu veya neyi geliştirebiliriz?',
              errorText: _error,
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryAction(
            _sending ? 'Gönderiliyor…' : 'Gönder',
            _sending ? null : _submit,
            icon: Icons.send_rounded,
          ),
        ],
      ),
    );
  }
}
