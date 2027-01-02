import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_brand.dart';
import '../core/app_strings.dart';
import '../models/language_station.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/locale_controller.dart';
import '../services/storage_service.dart';
import '../services/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/studio.dart';
import 'atlas_page.dart';
import 'challenge_hub_page.dart';
import 'discover_page.dart';
import 'language_page.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final User? user;
  final Future<void> Function() onLogout;
  final Future<void> Function()? onSignIn;
  final GlobalAudioController? audioController;
  final LeagueService? league;
  final ThemeController? themeController;
  final LocaleController? localeController;
  final LibraryService? libraryService;

  const HomeScreen({
    super.key,
    this.user,
    required this.onLogout,
    this.onSignIn,
    this.audioController,
    this.league,
    this.themeController,
    this.localeController,
    this.libraryService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final bool _ownsAudio = widget.audioController == null;
  late final GlobalAudioController _audio =
      widget.audioController ?? GlobalAudioController();
  late final LeagueService _league = widget.league ?? LeagueService();
  late final bool _ownsTheme = widget.themeController == null;
  late final ThemeController _theme =
      widget.themeController ?? ThemeController();
  late final bool _ownsLocale = widget.localeController == null;
  late final LocaleController _locale =
      widget.localeController ?? LocaleController();
  late final bool _ownsLibrary = widget.libraryService == null;
  late final LibraryService _library =
      widget.libraryService ?? LibraryService();
  final StorageService _storage = StorageService();

  int _nameRevision = 0;
  int _languageRequestId = 0;
  StudioTab _tab = StudioTab.discover;
  StudyLanguage? _quickLanguage;

  @override
  void initState() {
    super.initState();
    if (_ownsTheme) unawaited(_theme.load());
    if (_ownsLocale) unawaited(_locale.load());
    if (_ownsLibrary) {
      unawaited(_initOwnedLibrary());
    } else if (widget.user != null) {
      unawaited(_syncAllCloud());
    }
  }

  Future<void> _initOwnedLibrary() async {
    await _library.load();
    if (mounted && widget.user != null) {
      await _syncAllCloud();
    }
  }

  Future<void> _syncAllCloud() async {
    await Future.wait([
      _library.syncFavoritesWithCloud(_league),
      _library.syncPassportWithCloud(_league),
      _library.syncTracksWithCloud(_league),
    ]);
  }

  void _select(StudioTab value) {
    if (value != _tab) setState(() => _tab = value);
  }

  void _openLanguage(StudyLanguage lang) {
    setState(() {
      _quickLanguage = lang;
      _languageRequestId++;
      _tab = StudioTab.language;
    });
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          themeController: _theme,
          localeController: _locale,
          audioController: _audio,
          league: _league,
          storage: _storage,
        ),
      ),
    );
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilePassportScreen(
          user: widget.user,
          audioController: _audio,
          library: _library,
          league: _league,
          storage: _storage,
          onLogout: widget.onLogout,
          onSignIn: widget.onSignIn,
          onUsernameUpdated: () {
            if (mounted) setState(() => _nameRevision++);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (_ownsAudio) _audio.dispose();
    if (_ownsTheme) _theme.dispose();
    if (_ownsLocale) _locale.dispose();
    if (_ownsLibrary) _library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final preview = widget.user == null;
    final signedIn = !preview;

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
                      const Expanded(
                        child: Text(
                          AppBrand.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l.t('Ayarlar', 'Settings'),
                        onPressed: _openSettings,
                        color: z.textSecondary,
                        icon: const Icon(Icons.tune_rounded, size: 21),
                      ),
                      const SizedBox(width: 2),
                      IconButton.filledTonal(
                        tooltip: l.t(
                          'Profil & Pasaport',
                          'Profile & Passport',
                        ),
                        onPressed: _openProfile,
                        style: IconButton.styleFrom(
                          backgroundColor: z.surfaceElevated,
                          foregroundColor: z.textPrimary,
                          side: BorderSide(color: z.border),
                        ),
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
                    index: _tab.index,
                    children: [
                      DiscoverPage(
                        audioController: _audio,
                        library: _library,
                        league: _league,
                        signedIn: signedIn,
                        onOpenChallenge: () => _select(StudioTab.challenge),
                        onOpenProfile: _openProfile,
                        onSelectLanguage: _openLanguage,
                        onOpenAtlas: () => _select(StudioTab.atlas),
                      ),
                      AtlasPage(
                        audioController: _audio,
                        library: _library,
                        league: _league,
                        signedIn: signedIn,
                      ),
                      LanguagePage(
                        audioController: _audio,
                        library: _library,
                        league: _league,
                        signedIn: signedIn,
                        initialLanguage: _quickLanguage,
                        languageRequestId: _languageRequestId,
                      ),
                      ChallengeHubPage(
                        preview: preview,
                        league: _league,
                        audioController: _audio,
                        library: _library,
                        nameRevision: _nameRevision,
                        onAccount: _openProfile,
                        onSignIn: widget.onSignIn,
                        onBoardUpdated: () =>
                            setState(() => _nameRevision++),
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
          MiniPlayerBar(
            controller: _audio,
            library: _library,
            league: _league,
            signedIn: signedIn,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: z.border)),
            ),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: z.surface,
                surfaceTintColor: Colors.transparent,
                indicatorColor: z.navIndicator,
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (s) => TextStyle(
                    fontFamily: 'DM Sans',
                    fontSize: 11.5,
                    overflow: TextOverflow.ellipsis,
                    fontWeight: s.contains(WidgetState.selected)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: s.contains(WidgetState.selected)
                        ? z.textPrimary
                        : z.textSecondary,
                  ),
                ),
              ),
              child: NavigationBar(
                height: 68,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                selectedIndex: _tab.index,
                onDestinationSelected: (i) => _select(StudioTab.values[i]),
                destinations: [
                  for (final dest in StudioTab.values)
                    NavigationDestination(
                      icon: StudioGlyph(
                        dest,
                        size: 23,
                        color: z.textSecondary,
                        selected: false,
                      ),
                      selectedIcon: StudioGlyph(
                        dest,
                        size: 23,
                        color: z.amber,
                        selected: true,
                      ),
                      label: l.tabLabel(dest),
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
