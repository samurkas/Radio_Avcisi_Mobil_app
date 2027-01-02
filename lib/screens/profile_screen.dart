import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_strings.dart';
import '../data/countries.dart';
import '../data/passport_badges.dart';
import '../models/game_models.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'username_dialog.dart';

class ProfilePassportScreen extends StatefulWidget {
  final User? user;
  final GlobalAudioController audioController;
  final LibraryService library;
  final LeagueService league;
  final StorageService storage;
  final Future<void> Function() onLogout;
  final Future<void> Function()? onSignIn;
  final VoidCallback? onUsernameUpdated;

  const ProfilePassportScreen({
    super.key,
    required this.user,
    required this.audioController,
    required this.library,
    required this.league,
    required this.storage,
    required this.onLogout,
    this.onSignIn,
    this.onUsernameUpdated,
  });

  @override
  State<ProfilePassportScreen> createState() => _ProfilePassportScreenState();
}

class _ProfilePassportScreenState extends State<ProfilePassportScreen> {
  Future<void> _playStation(StationItem item) async {
    if (widget.audioController.activeStation?.streamUrl == item.streamUrl &&
        (widget.audioController.isPlaying || widget.audioController.isTuning)) {
      await widget.audioController.togglePlayPause();
      return;
    }
    await widget.audioController.playListening(item.toNowPlaying());
    await widget.library.recordListening(
      item,
      league: widget.league,
      signedIn: widget.user != null,
    );
  }

  Future<void> _editUsername() async {
    final l = context.l10n;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UsernameDialog(league: widget.league),
    );
    if (saved == true && mounted) {
      widget.onUsernameUpdated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l.t(
              'Sıralama kullanıcı adın kaydedildi.',
              'Leaderboard username saved.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _handleSignIn() async {
    await widget.onSignIn?.call();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleLogout() async {
    final l = context.l10n;
    try {
      await widget.onLogout();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Oturum işlemi tamamlanamadı. Tekrar dene.',
                'Session action failed. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleDeleteAccount() async {
    final user = widget.user;
    if (user == null) return;
    final z = context.zonara;
    final l = context.l10n;

    final step1 = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: z.surface,
        title: Text(l.t('Hesabın silinsin mi?', 'Delete your account?')),
        content: Text(
          l.t(
            'Günlük Av geçmişin, sıralama puanların, bulut favorilerin, pasaport damgaların, yakalanan şarkıların, kullanıcı adın ve hesabın kalıcı olarak silinecek. Bu işlem geri alınamaz.',
            'Your Daily Hunt history, leaderboard scores, cloud favorites, passport stamps, captured tracks, username, and account will be permanently deleted. This cannot be undone.',
          ),
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: Text(l.t('Vazgeç', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: Text(l.t('Devam et', 'Continue')),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: z.surface,
        title: Text(l.t('Son onay', 'Final confirmation')),
        content: Text(
          l.t(
            'Tüm sunucu ve hesap verilerinin kalıcı olarak silinmesini onaylıyor musun?',
            'Do you confirm permanently deleting all server and account data?',
          ),
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: Text(l.t('İptal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: Text(l.t('Kalıcı olarak sil', 'Delete permanently')),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) return;

    try {
      await widget.audioController.stopListening();
      await widget.league.deleteAccount();
      await widget.storage.resetStats();
      await widget.library.clearAllLocal();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(studioError(e, isEn: l.isEn))),
        );
      }
      return;
    }

    String feedback = l.t(
      'Hesabın ve verilerin silindi.',
      'Your account and data have been deleted.',
    );
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        feedback = l.t(
          'Sunucu oyun verilerin silindi. Google oturum kaydını tamamen kaldırmak için yeniden giriş yapıp tekrar dene.',
          'Your server data was deleted. Sign in again and retry to remove your Google auth record completely.',
        );
      } else {
        feedback = l.t(
          'Sunucu oyun verilerin silindi; ancak Google oturum kaydı silinemedi (${e.code}).',
          'Your server data was deleted, but your Google auth record could not be removed (${e.code}).',
        );
      }
    } catch (_) {
      feedback = l.t(
        'Sunucu oyun verilerin silindi; ancak Google oturum kaydı silinemedi.',
        'Your server data was deleted, but your Google auth record could not be removed.',
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(feedback)),
      );
      Navigator.of(context).pop();
    }
    await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = widget.user;
    final signedIn = user != null;
    final displayName =
        user?.displayName ??
        (widget.onSignIn != null
            ? l.t('Misafir Gezgin', 'Guest Explorer')
            : l.t('Çevrimdışı Profil', 'Offline Profile'));
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'R';

    return Scaffold(
      appBar: AppBar(
        leading: const LocalizedBackButton(),
        title: Text(l.t('Profil & Pasaport', 'Profile & Passport')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.library,
                widget.audioController,
              ]),
              builder: (context, _) {
                final z = context.zonara;
                final discovered = widget.library.discoveredCount;
                final totalCountries = kCuratedCountries.length;
                final progress = totalCountries > 0
                    ? (discovered / totalCountries).clamp(0.0, 1.0)
                    : 0.0;
                final stampedCountries = kCuratedCountries
                    .where((c) => widget.library.isCountryDiscovered(c.code))
                    .toList();
                final favorites = widget.library.favorites;
                final tracks = widget.library.savedTracks;
                final recent = widget.library.history.take(15).toList();
                final rank = resolveExplorerRank(discovered, isEn: l.isEn);
                final remaining = rank.remainingToNext(discovered);
                final badges = evaluatePassportBadges(
                  widget.library,
                  isEn: l.isEn,
                );
                final unlockedCount = badges.where((b) => b.unlocked).length;

                return ListView(
                  padding: studioPadding,
                  children: [
                    StudioPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: z.amberSoft,
                                child: Text(
                                  initial,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: z.amber,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(displayName, style: sectionTitle),
                                    const SizedBox(height: 3),
                                    Text(
                                      user?.email ??
                                          l.t(
                                            'Misafir modunda favorilerin ve pasaportun bu cihazda saklanır.',
                                            'In guest mode, your favorites and passport are stored on this device.',
                                          ),
                                      style: TextStyle(
                                        color: z.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (!signedIn && widget.onSignIn != null)
                            PrimaryAction(
                              l.t('Google ile giriş yap', 'Sign in with Google'),
                              _handleSignIn,
                              icon: Icons.login_rounded,
                            )
                          else if (signedIn)
                            OutlinedButton.icon(
                              onPressed: _editUsername,
                              icon: const Icon(Icons.edit_rounded, size: 18),
                              label: Text(
                                l.t(
                                  'Sıralama kullanıcı adı',
                                  'Leaderboard username',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    StudioPanel(
                      color: z.featurePanel,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.public_rounded, color: z.emerald),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l.t(
                                    'Dünya Ses Pasaportu',
                                    'World Audio Passport',
                                  ),
                                  style: sectionTitle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$discovered / $totalCountries',
                                style: TextStyle(
                                  color: z.amber,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: z.amberSoft,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: z.amber.withAlpha(120),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.military_tech_rounded,
                                      size: 15,
                                      color: z.amber,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        rank.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: z.amber,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                remaining != null
                                    ? l.t(
                                        'Sonraki rütbeye $remaining ülke',
                                        '$remaining countries to next rank',
                                      )
                                    : l.t(
                                        'En yüksek rütbedesin!',
                                        'You reached the highest rank!',
                                      ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: z.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              color: z.emerald,
                              backgroundColor: z.border,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final continent in Continent.values)
                                _ContinentChip(
                                  label: l.continentLabel(continent),
                                  found: kCuratedCountries
                                      .where(
                                        (c) =>
                                            c.continent == continent &&
                                            widget.library.isCountryDiscovered(
                                              c.code,
                                            ),
                                      )
                                      .length,
                                  total: kCuratedCountries
                                      .where((c) => c.continent == continent)
                                      .length,
                                ),
                            ],
                          ),
                          if (stampedCountries.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              l.t('Damgalanan ülkeler', 'Stamped countries'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: z.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final c in stampedCountries)
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      '${c.flag} ${l.countryName(c)}',
                                    ),
                                    backgroundColor: z.surface,
                                    side: BorderSide(color: z.border),
                                  ),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 12),
                            Text(
                              l.t(
                                'Atlas’tan canlı bir istasyon dinleyerek veya Meydan Okuma’da doğru tahmin yaparak ilk ülke damganı kazan.',
                                'Earn your first stamp by listening live from the Atlas or guessing right in a Challenge.',
                              ),
                              style: TextStyle(
                                color: z.textSecondary,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l.t(
                        'Keşif Rozetleri ($unlockedCount/${badges.length})',
                        'Explorer Badges ($unlockedCount/${badges.length})',
                      ),
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = box.maxWidth >= 300 ? 2 : 1;
                        final width = (box.maxWidth - 10 * (cols - 1)) / cols;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final badge in badges)
                              SizedBox(
                                width: width,
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: badge.unlocked
                                        ? z.emeraldSoft
                                        : z.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: badge.unlocked
                                          ? z.emerald.withAlpha(130)
                                          : z.border,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            badge.icon,
                                            size: 20,
                                            color: badge.unlocked
                                                ? z.emerald
                                                : z.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              badge.progressLabel,
                                              textAlign: TextAlign.end,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: badge.unlocked
                                                    ? z.emerald
                                                    : z.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        badge.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: badge.unlocked
                                              ? z.textPrimary
                                              : z.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        badge.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          height: 1.3,
                                          color: z.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l.t(
                        'Favori İstasyonlar · ${favorites.length}',
                        'Favorite Stations · ${favorites.length}',
                      ),
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    if (favorites.isEmpty)
                      Notice(
                        l.t(
                          'Henüz favori istasyonun yok. Keşfet, Atlas veya Dil Stüdyosu’nda kalbe dokunarak ekleyebilirsin.',
                          'No favorite stations yet. Tap the heart in Discover, Atlas, or Languages to save one.',
                        ),
                      )
                    else
                      StudioPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (int i = 0; i < favorites.length; i++) ...[
                              _LibraryStationTile(
                                item: favorites[i],
                                audioController: widget.audioController,
                                isFavorite: true,
                                onPlay: () => _playStation(favorites[i]),
                                onToggleFavorite: () =>
                                    widget.library.toggleFavorite(
                                      favorites[i],
                                      league: widget.league,
                                      signedIn: signedIn,
                                    ),
                              ),
                              if (i < favorites.length - 1)
                                Divider(height: 1, color: z.border),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      l.t(
                        'Yakalanan Şarkılar · ${tracks.length}',
                        'Captured Tracks · ${tracks.length}',
                      ),
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    if (tracks.isEmpty)
                      Notice(
                        l.t(
                          'Henüz yakaladığın şarkı yok. Çalarken oynatıcıyı açıp ayraç simgesine dokunarak parça adını kaydedebilirsin.',
                          'No captured tracks yet. Open the player while listening and tap the bookmark icon to save a track.',
                        ),
                      )
                    else
                      StudioPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (int i = 0; i < tracks.length; i++) ...[
                              _SavedTrackTile(
                                track: tracks[i],
                                onRemove: () => widget.library.removeSavedTrack(
                                  tracks[i].trackId,
                                  league: widget.league,
                                  signedIn: signedIn,
                                ),
                              ),
                              if (i < tracks.length - 1)
                                Divider(height: 1, color: z.border),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      l.t(
                        'Son Dinlenenler · ${recent.length}',
                        'Recently Played · ${recent.length}',
                      ),
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    if (recent.isEmpty)
                      Notice(
                        l.t(
                          'Henüz dinleme geçmişin yok.',
                          'No listening history yet.',
                        ),
                      )
                    else
                      StudioPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (int i = 0; i < recent.length; i++) ...[
                              _LibraryStationTile(
                                item: recent[i],
                                audioController: widget.audioController,
                                isFavorite: widget.library.isFavorite(
                                  recent[i].streamUrl,
                                ),
                                onPlay: () => _playStation(recent[i]),
                                onToggleFavorite: () =>
                                    widget.library.toggleFavorite(
                                      recent[i],
                                      league: widget.league,
                                      signedIn: signedIn,
                                    ),
                              ),
                              if (i < recent.length - 1)
                                Divider(height: 1, color: z.border),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 22),
                    StudioPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Kicker(l.t('HESAP İŞLEMLERİ', 'ACCOUNT')),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _handleLogout,
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(
                              signedIn
                                  ? l.t('Oturumu kapat', 'Sign out')
                                  : (widget.onSignIn != null
                                        ? l.t(
                                            'Giriş ekranına dön',
                                            'Back to sign in',
                                          )
                                        : l.t(
                                            'Önizlemeden çık',
                                            'Exit preview',
                                          )),
                            ),
                          ),
                          if (signedIn) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _handleDeleteAccount,
                              style: TextButton.styleFrom(
                                foregroundColor: z.coral,
                              ),
                              icon: const Icon(
                                Icons.delete_forever_rounded,
                                size: 19,
                              ),
                              label: Text(
                                l.t(
                                  'Hesabımı ve Verilerimi Sil',
                                  'Delete My Account & Data',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinentChip extends StatelessWidget {
  final String label;
  final int found;
  final int total;

  const _ContinentChip({
    required this.label,
    required this.found,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final hasAny = found > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: hasAny ? z.emeraldSoft : z.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasAny ? z.emerald.withAlpha(110) : z.border,
        ),
      ),
      child: Text(
        '$label · $found/$total',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: hasAny ? z.textPrimary : z.textSecondary,
        ),
      ),
    );
  }
}

class _LibraryStationTile extends StatelessWidget {
  final StationItem item;
  final GlobalAudioController audioController;
  final bool isFavorite;
  final VoidCallback onPlay;
  final VoidCallback onToggleFavorite;

  const _LibraryStationTile({
    required this.item,
    required this.audioController,
    required this.isFavorite,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final isActive = audioController.activeStation?.streamUrl == item.streamUrl;
    final isPlaying = isActive && audioController.isPlaying;
    final countryLabel = item.countryCode.isNotEmpty
        ? l.countryNameByCode(item.countryCode, fallback: item.countryName)
        : item.countryName;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isActive ? z.amberSoft : z.surfaceElevated,
        child: Icon(
          isPlaying ? Icons.graphic_eq_rounded : Icons.radio_rounded,
          color: isActive ? z.amber : z.mint,
          size: 20,
        ),
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (countryLabel.isNotEmpty) countryLabel,
          if (item.language.isNotEmpty) l.localizeLanguage(item.language),
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: z.textSecondary, fontSize: 12.5),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isFavorite
                ? l.t('Favorilerden çıkar', 'Remove favorite')
                : l.t('Favorilere ekle', 'Add to favorites'),
            icon: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isFavorite ? z.coral : z.textSecondary,
              size: 20,
            ),
            onPressed: onToggleFavorite,
          ),
          Icon(
            isPlaying
                ? Icons.pause_circle_outline_rounded
                : Icons.play_arrow_rounded,
            color: isActive ? z.amber : z.textSecondary,
          ),
        ],
      ),
      onTap: onPlay,
    );
  }
}

class _SavedTrackTile extends StatelessWidget {
  final SavedTrack track;
  final VoidCallback onRemove;

  const _SavedTrackTile({required this.track, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final country = track.countryCode.isNotEmpty
        ? l.countryNameByCode(track.countryCode, fallback: track.countryName)
        : track.countryName;
    final date = l.formatDate(track.capturedAt);
    final subtitle = [
      if (track.stationName.isNotEmpty) track.stationName,
      if (country.isNotEmpty) country,
      if (date.isNotEmpty) date,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: z.amberSoft,
                child: Icon(Icons.music_note_rounded, color: z.amber, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: z.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: z.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l.t('Şarkıyı kaldır', 'Remove track'),
                onPressed: onRemove,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: z.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.play_circle_outline_rounded,
                  size: 15,
                  color: z.coral,
                ),
                label: const Text(
                  'YouTube Music',
                  style: TextStyle(fontSize: 11.5),
                ),
                onPressed: () => launchUrl(
                  track.youtubeMusicSearchUri,
                  mode: LaunchMode.externalApplication,
                ),
              ),
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.graphic_eq_rounded,
                  size: 15,
                  color: z.emerald,
                ),
                label: const Text('Spotify', style: TextStyle(fontSize: 11.5)),
                onPressed: () => launchUrl(
                  track.spotifySearchUri,
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
