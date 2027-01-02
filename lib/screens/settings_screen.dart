import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_brand.dart';
import '../core/app_strings.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/locale_controller.dart';
import '../services/storage_service.dart';
import '../services/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'feedback_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final ThemeController themeController;
  final LocaleController? localeController;
  final GlobalAudioController audioController;
  final LeagueService league;
  final StorageService storage;

  const SettingsScreen({
    super.key,
    required this.themeController,
    this.localeController,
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
    final l = context.l10n;
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Bu önizleme sürümünde bağlantı yapılandırılmamış.',
                'This link is not configured in this preview build.',
              ),
            ),
          ),
        );
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showHelpSheet() {
    final z = context.zonara;
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.t(
                  '${AppBrand.appName} Nasıl Çalışır?',
                  'How does ${AppBrand.appName} work?',
                ),
                style: sectionTitle,
              ),
              const SizedBox(height: 14),
              _HelpRow(
                icon: Icons.explore_rounded,
                title: l.t(
                  'Keşfet & Canlı Dünya Atlası',
                  'Discover & Live World Atlas',
                ),
                body: l.t(
                  '61 ülkeden doğrulanmış canlı radyoları gece/gündüz haritasında keşfet, favorilere ekle ve arka planda dinle.',
                  'Explore verified live radio across 61 countries on a day/night map, save favorites, and listen in the background.',
                ),
                color: z.amber,
              ),
              _HelpRow(
                icon: Icons.translate_rounded,
                title: l.t('Dil Stüdyosu', 'Language Studio'),
                body: l.t(
                  'Hedef diline göre konuşma, haber veya müzik kanallarını filtrele ve kulağını geliştir.',
                  'Filter talk, news, or music stations in your target language and train your ear.',
                ),
                color: z.mint,
              ),
              _HelpRow(
                icon: Icons.public_rounded,
                title: l.t('Yarışma & Pasaport', 'Challenge & Passport'),
                body: l.t(
                  'Günlük Av ve Pratik modlarıyla ülkeyi tahmin et, Dünya Ses Pasaportu’nda yeni ülke damgaları topla.',
                  'Guess countries in Daily Hunt or Practice and collect new stamps in your World Audio Passport.',
                ),
                color: z.emerald,
              ),
              const SizedBox(height: 8),
              PrimaryAction(
                l.t('Tamam', 'Got it'),
                () => Navigator.of(ctx).pop(),
                icon: Icons.check_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmResetStats() async {
    final z = context.zonara;
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: z.surface,
        title: Text(
          l.t(
            'Yerel pratik istatistikleri sıfırlansın mı?',
            'Reset local practice stats?',
          ),
        ),
        content: Text(
          l.t(
            'Bu cihazdaki pratik rekorları silinecek. Favorilerin, yakalanan şarkıların, ses pasaportun, dil, ses ve tema tercihlerin korunur.',
            'Practice records on this device will be cleared. Your favorites, captured tracks, audio passport, language, volume, and theme preferences are kept.',
          ),
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(l.t('Vazgeç', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: Text(l.t('Sıfırla', 'Reset')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.storage.resetStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Yerel pratik istatistikleri sıfırlandı.',
                'Local practice stats cleared.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final activeLocale =
        widget.localeController ?? ZonaraLocaleScope.controllerOf(context);
    return Scaffold(
      appBar: AppBar(
        leading: const LocalizedBackButton(),
        title: Text(l.t('Ayarlar', 'Settings')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: studioPadding,
              children: [
                Kicker(l.t('GÖRÜNÜM', 'APPEARANCE')),
                const SizedBox(height: 8),
                StudioPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListenableBuilder(
                        listenable: widget.themeController,
                        builder: (context, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l.t('Tema seçimi', 'Theme'),
                              style: sectionTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l.t(
                                'Açık, koyu veya sistem görünümünü kullan.',
                                'Use light, dark, or system appearance.',
                              ),
                              style: TextStyle(
                                color: z.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SegmentedButton<ThemeMode>(
                              segments: [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  icon: const Icon(
                                    Icons.brightness_auto_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l.t('Sistem', 'System'),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  icon: const Icon(
                                    Icons.dark_mode_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l.t('Koyu', 'Dark'),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  icon: const Icon(
                                    Icons.light_mode_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l.t('Açık', 'Light'),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
                      if (activeLocale != null) ...[
                        Divider(color: z.border, height: 28),
                        ListenableBuilder(
                          listenable: activeLocale,
                          builder: (context, _) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l.t('Dil seçimi', 'Language'),
                                style: sectionTitle,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                l.t(
                                  'Cihaz dilini otomatik takip edebilir veya istediğin dili seçebilirsin.',
                                  'Follow your device language automatically or pick one manually.',
                                ),
                                style: TextStyle(
                                  color: z.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SegmentedButton<AppLanguage>(
                                segments: [
                                  ButtonSegment(
                                    value: AppLanguage.system,
                                    label: Text(
                                      l.t('Sistem', 'System'),
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const ButtonSegment(
                                    value: AppLanguage.tr,
                                    label: Text(
                                      'Türkçe',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const ButtonSegment(
                                    value: AppLanguage.en,
                                    label: Text(
                                      'English',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                selected: {activeLocale.language},
                                showSelectedIcon: false,
                                onSelectionChanged: (sel) =>
                                    activeLocale.setLanguage(sel.first),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Kicker(l.t('SES & OYNATMA', 'AUDIO & PLAYBACK')),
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
                                Expanded(
                                  child: Text(
                                    l.t('Varsayılan Ses', 'Default Volume'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  l.formatPercent((_volume * 100).round()),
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
                              title: Text(
                                l.t('Titreşim Geri Bildirimi', 'Haptic Feedback'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                l.t(
                                  'Tahminlerde hafif dokunsal geri bildirim',
                                  'Subtle tactile feedback on guesses',
                                ),
                                style: TextStyle(
                                  color: z.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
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
                Kicker(l.t('YARDIM & DESTEK', 'HELP & SUPPORT')),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.help_outline_rounded),
                        title: Text(l.t('Nasıl çalışır?', 'How it works')),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _showHelpSheet,
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.feedback_rounded),
                        title: Text(
                          l.t(
                            'Beta geri bildirimi gönder',
                            'Send beta feedback',
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            FeedbackSheet.show(context, league: widget.league),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Kicker(l.t('VERİ & YASAL', 'DATA & LEGAL')),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_rounded),
                        title: Text(
                          l.t('Gizlilik Politikası', 'Privacy Policy'),
                        ),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                        ),
                        onTap: () => _openLegal(AppBrand.privacyUri),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.description_rounded),
                        title: Text(
                          l.t('Kullanım Koşulları', 'Terms of Use'),
                        ),
                        trailing: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                        ),
                        onTap: () => _openLegal(AppBrand.termsUri),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.no_accounts_rounded),
                        title: Text(
                          l.t('Hesap ve Veri Silme', 'Account & Data Deletion'),
                        ),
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
                  label: Text(
                    l.t(
                      'Yerel Pratik İstatistiklerini Sıfırla',
                      'Reset Local Practice Stats',
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: z.coral,
                    side: BorderSide(color: z.coral.withAlpha(120)),
                  ),
                ),
                const SizedBox(height: 20),
                Kicker(l.t('HAKKINDA', 'ABOUT')),
                const SizedBox(height: 8),
                StudioPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_outline_rounded),
                        title: Text(_versionText),
                        subtitle: Text(
                          l.t(
                            AppBrand.tagline,
                            'Tune into the live sound of Earth.',
                          ),
                          style: TextStyle(color: z.textSecondary),
                        ),
                      ),
                      Divider(height: 1, color: z.border),
                      ListTile(
                        leading: const Icon(Icons.article_rounded),
                        title: Text(
                          l.t('Açık kaynak lisansları', 'Open-source licenses'),
                        ),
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
                  l.t(
                    'Radio Browser Açık Dizin · © OpenStreetMap katkıcıları',
                    'Radio Browser Open Directory · © OpenStreetMap contributors',
                  ),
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
