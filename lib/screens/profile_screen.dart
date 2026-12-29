import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
    await widget.library.recordListening(item);
  }

  Future<void> _editUsername() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UsernameDialog(league: widget.league),
    );
    if (saved == true && mounted) {
      widget.onUsernameUpdated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sıralama kullanıcı adın kaydedildi.')),
      );
    }
  }

  Future<void> _handleSignIn() async {
    await widget.onSignIn?.call();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleLogout() async {
    try {
      await widget.onLogout();
      if (mounted) Navigator.of(context).pop();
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

  Future<void> _handleDeleteAccount() async {
    final user = widget.user;
    if (user == null) return;
    final z = context.zonara;

    final step1 = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: z.surface,
        title: const Text('Hesabın silinsin mi?'),
        content: Text(
          'Günlük Av geçmişin, sıralama puanların, bulut favorilerin, kullanıcı adın ve hesabın kalıcı olarak silinecek. Bu işlem geri alınamaz.',
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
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
        backgroundColor: z.surface,
        title: const Text('Son onay'),
        content: Text(
          'Tüm sunucu ve hesap verilerinin kalıcı olarak silinmesini onaylıyor musun?',
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kalıcı olarak sil'),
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
      Navigator.of(context).pop();
    }
    await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final signedIn = user != null;
    final displayName =
        user?.displayName ??
        (widget.onSignIn != null ? 'Misafir Gezgin' : 'Cihaz önizlemesi');
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'Z';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pasaport')),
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
                final recent = widget.library.history.take(15).toList();
                final rank = resolveExplorerRank(discovered);
                final remaining = rank.remainingToNext(discovered);
                final badges = evaluatePassportBadges(widget.library);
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
                                          'Misafir modunda favorilerin ve pasaportun bu cihazda saklanır.',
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
                              'Google ile giriş yap',
                              _handleSignIn,
                              icon: Icons.login_rounded,
                            )
                          else if (signedIn)
                            OutlinedButton.icon(
                              onPressed: _editUsername,
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Sıralama kullanıcı adı'),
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
                              const Expanded(
                                child: Text(
                                  'Dünya Ses Pasaportu',
                                  style: sectionTitle,
                                ),
                              ),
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
                                    Text(
                                      rank.title,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: z.amber,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                remaining != null
                                    ? 'Sonraki rütbeye $remaining ülke'
                                    : 'En yüksek rütbedesin!',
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
                                  label: continent.labelTr,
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
                              'Damgalanan ülkeler',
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
                                    label: Text('${c.flag} ${c.nameTr}'),
                                    backgroundColor: z.surface,
                                    side: BorderSide(color: z.border),
                                  ),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 12),
                            Text(
                              'Atlas’tan canlı bir istasyon dinleyerek veya Meydan Okuma’da doğru tahmin yaparak ilk ülke damganı kazan.',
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
                      'Keşif Rozetleri ($unlockedCount/${badges.length})',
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
                                          const Spacer(),
                                          Text(
                                            badge.progressLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: badge.unlocked
                                                  ? z.emerald
                                                  : z.textSecondary,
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
                      'Favori İstasyonlar · ${favorites.length}',
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    if (favorites.isEmpty)
                      const Notice(
                        'Henüz favori istasyonun yok. Keşfet, Atlas veya Dil Stüdyosu’nda kalbe dokunarak ekleyebilirsin.',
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
                      'Son Dinlenenler · ${recent.length}',
                      style: sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    if (recent.isEmpty)
                      const Notice('Henüz dinleme geçmişin yok.')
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
                          const Kicker('HESAP İŞLEMLERİ'),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _handleLogout,
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(
                              signedIn
                                  ? 'Oturumu kapat'
                                  : (widget.onSignIn != null
                                        ? 'Giriş ekranına dön'
                                        : 'Önizlemeden çık'),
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
                                Icons.delete_forever_outlined,
                                size: 19,
                              ),
                              label: const Text('Hesabımı ve Verilerimi Sil'),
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
    final isActive = audioController.activeStation?.streamUrl == item.streamUrl;
    final isPlaying = isActive && audioController.isPlaying;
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
          if (item.countryName.isNotEmpty) item.countryName,
          if (item.language.isNotEmpty) item.language,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: z.textSecondary, fontSize: 12.5),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isFavorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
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
