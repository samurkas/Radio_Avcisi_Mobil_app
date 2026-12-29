import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_brand.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/studio.dart';
import 'board_page.dart';
import 'daily_page.dart';
import 'feedback_sheet.dart';
import 'language_page.dart';
import 'practice_page.dart';
import 'username_dialog.dart';

class HomeScreen extends StatefulWidget {
  final User? user;
  final Future<void> Function() onLogout;
  final Future<void> Function()? onSignIn;
  final GlobalAudioController? audioController;
  final LeagueService? league;

  const HomeScreen({
    super.key,
    this.user,
    required this.onLogout,
    this.onSignIn,
    this.audioController,
    this.league,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final bool _ownsAudio = widget.audioController == null;
  late final GlobalAudioController _audio =
      widget.audioController ?? GlobalAudioController();
  late final LeagueService _league = widget.league ?? LeagueService();
  final StorageService _storage = StorageService();

  int nameRevision = 0;
  StudioTab tab = StudioTab.daily;

  void select(StudioTab value) {
    if (value != tab) setState(() => tab = value);
  }

  @override
  void dispose() {
    if (_ownsAudio) _audio.dispose();
    super.dispose();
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

  Future<void> _handleDeleteAccount() async {
    final user = widget.user;
    if (user == null) return;

    final step1 = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hesabın silinsin mi?'),
        content: const Text(
          'Günlük Av geçmişin, sıralama puanların, kullanıcı adın ve hesabın kalıcı olarak silinecek. Bu işlem geri alınamaz.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Devam et'),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Son onay'),
        content: const Text(
          'Tüm sunucu ve hesap verilerinin kalıcı olarak silinmesini onaylıyor musun?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kalıcı olarak sil'),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) return;

    try {
      await _audio.stopListening();
      await _league.deleteAccount();
      await _storage.resetStats();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(studioError(e))),
        );
      }
      return;
    }

    String feedback = 'Hesabın ve verilerin silindi.';
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        feedback =
            'Sunucu oyun verilerin silindi. Google oturum kaydını tamamen kaldırmak için yeniden giriş yapıp tekrar dene.';
      } else {
        feedback =
            'Sunucu oyun verilerin silindi; ancak Google oturum kaydı silinemedi (${e.code}).';
      }
    } catch (_) {
      feedback =
          'Sunucu oyun verilerin silindi; ancak Google oturum kaydı silinemedi.';
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(feedback)),
      );
    }
    await widget.onLogout();
  }

  Future<void> _showSettingsSheet() async {
    final stats = await _storage.loadStats();
    String versionText = AppBrand.appName;
    try {
      final info = await PackageInfo.fromPlatform();
      versionText = '${AppBrand.appName} ${info.version} (${info.buildNumber})';
    } catch (_) {
      versionText = AppBrand.appName;
    }
    if (!mounted) return;

    double volume = stats.volume;
    bool haptics = stats.hapticsEnabled;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.tune_rounded, color: AppColors.amber),
                  SizedBox(width: 8),
                  Text('Ayarlar', style: sectionTitle),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Varsayılan Ses',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    '%${(volume * 100).round()}',
                    style: const TextStyle(
                      color: AppColors.amber,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                value: volume,
                activeColor: AppColors.amber,
                onChanged: (v) {
                  setSheetState(() => volume = v);
                  _audio.setVolume(v, persist: false);
                },
                onChangeEnd: (v) async {
                  await _storage.saveVolume(v);
                  await _audio.setVolume(v, persist: false);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Titreşim Geri Bildirimi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Tahminlerde hafif dokunsal geri bildirim',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                activeThumbColor: AppColors.amber,
                value: haptics,
                onChanged: (val) async {
                  setSheetState(() => haptics = val);
                  await _storage.saveHaptics(val);
                },
              ),
              const Divider(color: AppColors.border, height: 22),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.feedback_outlined),
                title: const Text('Beta geri bildirimi gönder'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  FeedbackSheet.show(context, league: _league);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Gizlilik Politikası'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => _openLegal(AppBrand.privacyUri),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined),
                title: const Text('Kullanım Koşulları'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => _openLegal(AppBrand.termsUri),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      backgroundColor: AppColors.surface,
                      title: const Text('Yerel istatistikler sıfırlansın mı?'),
                      content: const Text(
                        'Bu cihazdaki pratik rekorları silinecek. Dil ve ses tercihlerin korunur.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: const Text('Vazgeç'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Sıfırla'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await _storage.resetStats();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Yerel istatistikler sıfırlandı.'),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Yerel İstatistikleri Sıfırla'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coral,
                  side: BorderSide(color: AppColors.coral.withAlpha(120)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$versionText · Radio Browser & OpenStreetMap',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> account() async {
    final user = widget.user;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              user?.displayName ??
                  (widget.onSignIn != null
                      ? 'Misafir Modu'
                      : 'Cihaz önizlemesi'),
              style: sectionTitle,
            ),
            const SizedBox(height: 6),
            Text(
              user?.email ??
                  'Canlı radyolar ve serbest pratik açık. Günlük seri ve sıralama için Google hesabınla giriş yapabilirsin.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (user == null && widget.onSignIn != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PrimaryAction(
                  'Google ile giriş yap',
                  () => Navigator.pop(ctx, 'signin'),
                  icon: Icons.login_rounded,
                ),
              ),
            if (user != null)
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx, 'username'),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Sıralama kullanıcı adı'),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(ctx, 'logout'),
              icon: const Icon(Icons.logout),
              label: Text(
                user == null
                    ? (widget.onSignIn != null
                          ? 'Giriş ekranına dön'
                          : 'Önizlemeden çık')
                    : 'Oturumu kapat',
              ),
            ),
            if (user != null) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                icon: const Icon(Icons.delete_forever_outlined, size: 19),
                label: const Text('Hesabımı ve Verilerimi Sil'),
              ),
            ],
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'signin') {
      await widget.onSignIn?.call();
      return;
    }
    if (action == 'username') {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => UsernameDialog(league: _league),
      );
      if (saved == true && mounted) {
        setState(() => nameRevision++);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sıralama kullanıcı adın kaydedildi.')),
        );
      }
      return;
    }
    if (action == 'delete') {
      await _handleDeleteAccount();
      return;
    }
    if (action == 'logout') {
      try {
        await widget.onLogout();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Oturum işlemi tamamlanamadı. Tekrar dene.'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.user == null;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 9, 12, 10),
                  child: Row(
                    children: [
                      const BrandLogo(size: 36),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          AppBrand.appName,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ayarlar',
                        onPressed: _showSettingsSheet,
                        icon: const Icon(Icons.tune_rounded, size: 21),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Hesabım',
                        onPressed: account,
                        icon: const Icon(
                          Icons.person_outline_rounded,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: tab.index,
                    children: [
                      DailyPage(
                        preview: preview,
                        league: _league,
                        audioController: _audio,
                        onBoard: () => setState(() {
                          nameRevision++;
                          tab = StudioTab.boards;
                        }),
                        onAccount: account,
                        onSignIn: widget.onSignIn,
                      ),
                      PracticePage(audioController: _audio),
                      LanguagePage(audioController: _audio),
                      BoardScreen(
                        key: ValueKey(nameRevision),
                        preview: preview,
                        league: _league,
                        onSignIn: widget.onSignIn,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayerBar(controller: _audio),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: AppColors.surface,
                indicatorColor: const Color(0xff355248),
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (s) => TextStyle(
                    fontSize: 11,
                    fontWeight: s.contains(WidgetState.selected)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: s.contains(WidgetState.selected)
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              child: NavigationBar(
                height: 68,
                selectedIndex: tab.index,
                onDestinationSelected: (i) => select(StudioTab.values[i]),
                destinations: [
                  for (final dest in StudioTab.values)
                    NavigationDestination(
                      icon: StudioGlyph(
                        dest,
                        size: 23,
                        color: AppColors.textSecondary,
                      ),
                      selectedIcon: StudioGlyph(
                        dest,
                        size: 23,
                        color: AppColors.amber,
                      ),
                      label: dest.label,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
