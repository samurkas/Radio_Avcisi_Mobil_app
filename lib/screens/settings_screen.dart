import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_brand.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/storage_service.dart';
import '../services/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'feedback_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final ThemeController themeController;
  final GlobalAudioController audioController;
  final LeagueService league;
  final StorageService storage;

  const SettingsScreen({
    super.key,
    required this.themeController,
    required this.audioController,
    required this.league,
    required this.storage,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _volume = 0.8;
  bool _haptics = true;
  bool _loading = true;
  String _versionText = AppBrand.appName;

  @override
  void initState() {
    super.initState();
    unawaited(_loadStats());
    unawaited(_loadVersion());
  }

  Future<void> _loadStats() async {
    final stats = await widget.storage.loadStats();
    if (!mounted) return;
    setState(() {
      _volume = stats.volume;
      _haptics = stats.hapticsEnabled;
      _loading = false;
    });
  }

  Future<void> _loadVersion() async {
    String versionText = AppBrand.appName;
    try {
      final info = await PackageInfo.fromPlatform();
      versionText = '${AppBrand.appName} ${info.version} (${info.buildNumber})';
    } catch (_) {
      versionText = AppBrand.appName;
    }
    if (!mounted) return;
    setState(() => _versionText = versionText);
  }

  Future<void> _openLegal(Uri? uri) async {
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu önizleme sürümünde bağlantı yapılandırılmamış.'),
          ),
        );
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showHelpSheet() {
    final z = context.zonara;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${AppBrand.appName} Nasıl Çalışır?', style: sectionTitle),
            const SizedBox(height: 14),
            _HelpRow(
              icon: Icons.explore_outlined,
              title: 'Keşfet & Canlı Dünya Atlası',
              body:
                  '61 ülkeden doğrulanmış canlı radyoları gece/gündüz haritasında keşfet, favorilere ekle ve arka planda dinle.',
              color: z.amber,
            ),
            _HelpRow(
              icon: Icons.translate_rounded,
              title: 'Dil Stüdyosu',
              body:
                  'Hedef diline göre konuşma, haber veya müzik kanallarını filtrele ve kulağını geliştir.',
              color: z.mint,
            ),
            _HelpRow(
              icon: Icons.public_rounded,
              title: 'Meydan Okuma & Pasaport',
              body:
                  'Günlük Av ve Pratik modlarıyla ülkeyi tahmin et, Dünya Ses Pasaportu’nda yeni ülke damgaları topla.',
              color: z.emerald,
            ),
            const SizedBox(height: 8),
            PrimaryAction(
              'Tamam',
              () => Navigator.of(ctx).pop(),
              icon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmResetStats() async {
    final z = context.zonara;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: z.surface,
        title: const Text('Yerel pratik istatistikleri sıfırlansın mı?'),
        content: Text(
          'Bu cihazdaki pratik rekorları silinecek. Favorilerin, ses pasaportun, dil, ses ve tema tercihlerin korunur.',
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.storage.resetStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Yerel pratik istatistikleri sıfırlandı.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: studioPadding,
              children: [
                const Kicker('GÖRÜNÜM'),
                const SizedBox(height: 8),
                StudioPanel(
                  child: ListenableBuilder(
                    listenable: widget.themeController,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Tema seçimi', style: sectionTitle),
                        const SizedBox(height: 6),
                        Text(
                          'Açık, koyu veya sistem görünümünü kullan.',
                          style: TextStyle(
                            color: z.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded, size: 17),
                              label: Text('Sistem'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded, size: 17),
                              label: Text('Koyu'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded, size: 17),
                              label: Text('Açık'),
                            ),
                          ],
                          selected: {widget.themeController.mode},
                          showSelectedIcon: false,
                          onSelectionChanged: (sel) =>
                              widget.themeController.setMode(sel.first),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Kicker('SES & OYNATMA'),
                const SizedBox(height: 8),
                StudioPanel(
                  child: _loading
                      ? const LinearProgressIndicator()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.volume_up_rounded,
                                  color: z.textSecondary,
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'Varsayılan Ses',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const Spacer(),
                                Text(
                                  '%${(_volume * 100).round()}',
                                  style: TextStyle(
                                    color: z.amber,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _volume,
                              activeColor: z.amber,
                              onChanged: (v) {
                                setState(() => _volume = v);
                                widget.audioController.setVolume(
                                  v,
                                  persist: false,
                                );
                              },
                              onChangeEnd: (v) async {
                                await widget.storage.saveVolume(v);
                                await widget.audioController.setVolume(
                                  v,
                                  persist: false,
                                );
                              },
                            ),
                            Divider(color: z.border, height: 18),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Titreşim Geri Bildirimi',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Tahminlerde hafif dokunsal geri bildirim',
                                style: TextStyle(
                                  color: z.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              activeThumbColor: z.amber,
                              value: _haptics,
                              onChanged: (val) async {
                                setState(() => _haptics = val);
                                await widget.storage.saveHaptics(val);
                              },
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 18),
                const Kicker('YARDIM & DESTEK'),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.help_outline_rounded),
                        title: const Text('Nasıl çalışır?'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _showHelpSheet,
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.feedback_outlined),
                        title: const Text('Beta geri bildirimi gönder'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            FeedbackSheet.show(context, league: widget.league),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Kicker('VERİ & YASAL'),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Gizlilik Politikası'),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                        ),
                        onTap: () => _openLegal(AppBrand.privacyUri),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: const Text('Kullanım Koşulları'),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                        ),
                        onTap: () => _openLegal(AppBrand.termsUri),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.no_accounts_outlined),
                        title: const Text('Hesap ve Veri Silme'),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                        ),
                        onTap: () => _openLegal(AppBrand.deleteAccountUri),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _confirmResetStats,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Yerel Pratik İstatistiklerini Sıfırla'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: z.coral,
                    side: BorderSide(color: z.coral.withAlpha(120)),
                  ),
                ),
                const SizedBox(height: 20),
                const Kicker('HAKKINDA'),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_outline_rounded),
                        title: Text(_versionText),
                        subtitle: Text(
                          AppBrand.tagline,
                          style: TextStyle(color: z.textSecondary),
                        ),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.article_outlined),
                        title: const Text('Açık kaynak lisansları'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: AppBrand.appName,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Radio Browser Açık Dizin · © OpenStreetMap katkıcıları · © CARTO',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: z.textSecondary, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color color;

  const _HelpRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: z.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: z.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
