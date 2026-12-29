import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/countries.dart';
import '../models/language_station.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/radio_audio_controller.dart';
import '../services/radio_browser_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

enum _LanguageFilter {
  all('Tümü'),
  spoken('Konuşma / Haber'),
  music('Müzik'),
  favorites('Favoriler');

  final String label;
  const _LanguageFilter(this.label);
}

class LanguagePage extends StatefulWidget {
  final RadioBrowserService? directory;
  final GlobalAudioController? audioController;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;
  final StudyLanguage? initialLanguage;
  final int languageRequestId;

  const LanguagePage({
    super.key,
    this.directory,
    this.audioController,
    this.library,
    this.league,
    this.signedIn = false,
    this.initialLanguage,
    this.languageRequestId = 0,
  });

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  late final directory = widget.directory ?? RadioBrowserService();
  late final bool _ownsAudio = widget.audioController == null;
  late final GlobalAudioController audio =
      widget.audioController ?? GlobalAudioController();
  final TextEditingController _searchController = TextEditingController();

  StudyLanguage? language;
  List<LanguageStation> stations = [];
  String _searchQuery = '';
  _LanguageFilter _filter = _LanguageFilter.all;
  bool loading = false;
  int query = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.initialLanguage != null) {
      unawaited(select(widget.initialLanguage!));
    } else {
      restore();
    }
  }

  @override
  void didUpdateWidget(covariant LanguagePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLanguage != null &&
        (widget.languageRequestId != oldWidget.languageRequestId ||
            widget.initialLanguage != oldWidget.initialLanguage)) {
      unawaited(select(widget.initialLanguage!));
    }
  }

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final last = StudyLanguage.values
        .where((l) => l.name == prefs.getString('radio_study_language'))
        .firstOrNull;
    if (mounted && language == null && last != null) await select(last);
  }

  @override
  void dispose() {
    query++;
    _searchController.dispose();
    if (_ownsAudio) audio.dispose();
    directory.dispose();
    super.dispose();
  }

  Future<void> select(StudyLanguage next) async {
    final request = ++query;
    setState(() {
      language = next;
      stations = [];
      error = null;
      loading = true;
      _searchQuery = '';
      _filter = _LanguageFilter.all;
      _searchController.clear();
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || request != query) return;
      await prefs.setString('radio_study_language', next.name);
      final rows = await directory.languageStations(next);
      if (mounted && request == query) setState(() => stations = rows);
    } catch (_) {
      if (mounted && request == query) {
        setState(
          () => error =
              'Kanallar alınamadı. Bağlantını kontrol edip tekrar dene.',
        );
      }
    } finally {
      if (mounted && request == query) setState(() => loading = false);
    }
  }

  Future<void> listen(LanguageStation station) async {
    if (audio.activeStation?.streamUrl == station.url &&
        (audio.isPlaying || audio.isTuning)) {
      await audio.togglePlayPause();
      return;
    }
    final item = StationItem.fromLanguage(
      station,
      fallbackLabel: language?.label ?? '',
    );
    await audio.playListening(item.toNowPlaying());
    await widget.library?.recordListening(item);
  }

  Future<void> _toggleFavorite(LanguageStation station) async {
    final library = widget.library;
    if (library == null) return;
    final item = StationItem.fromLanguage(
      station,
      fallbackLabel: language?.label ?? '',
    );
    await library.toggleFavorite(
      item,
      league: widget.league,
      signedIn: widget.signedIn,
    );
  }

  Future<void> pick() async {
    final z = context.zonara;
    final next = await showModalBottomSheet<StudyLanguage>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Text('Dinlemek istediğin dil', style: sectionTitle),
          ),
          for (final l in StudyLanguage.values)
            ListTile(
              title: Text(l.label),
              leading: Text(
                l.name.toUpperCase(),
                style: TextStyle(color: z.mint, fontWeight: FontWeight.w700),
              ),
              trailing: l == language ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(ctx, l),
            ),
        ],
      ),
    );
    if (mounted && next != null) await select(next);
  }

  List<LanguageStation> get _filteredStations {
    final q = _searchQuery.trim().toLowerCase();
    final lib = widget.library;
    return stations.where((entry) {
      switch (_filter) {
        case _LanguageFilter.spoken:
          if (!entry.spoken) return false;
        case _LanguageFilter.music:
          if (entry.spoken) return false;
        case _LanguageFilter.favorites:
          if (lib == null || !lib.isFavorite(entry.url)) return false;
        case _LanguageFilter.all:
          break;
      }
      if (q.isEmpty) return true;
      final countryName =
          findCountryByCode(entry.country)?.nameTr.toLowerCase() ?? '';
      return entry.name.toLowerCase().contains(q) ||
          entry.country.toLowerCase().contains(q) ||
          countryName.contains(q) ||
          entry.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final listenable = widget.library != null
        ? Listenable.merge([audio, widget.library!])
        : audio;
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final z = context.zonara;
        final filtered = _filteredStations;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Kicker('DİNLEME STÜDYOSU'),
                    const SizedBox(height: 8),
                    const Text('Dil Stüdyosu', style: heroTitle),
                    const SizedBox(height: 8),
                    Text(
                      'Bir dil seç, arka planda kesintisiz dinleyerek kulağını geliştir.',
                      style: TextStyle(
                        fontSize: 16,
                        color: z.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (language == null)
                      LayoutBuilder(
                        builder: (context, box) {
                          final columns = box.maxWidth >= 300 ? 2 : 1;
                          final width =
                              (box.maxWidth - 10 * (columns - 1)) / columns;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final l in StudyLanguage.values)
                                SizedBox(
                                  width: width,
                                  child: StudioPanel(
                                    padding: EdgeInsets.zero,
                                    child: InkWell(
                                      onTap: () => select(l),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  l.name.toUpperCase(),
                                                  style: TextStyle(
                                                    color: z.amber,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 22,
                                                    letterSpacing: -1,
                                                  ),
                                                ),
                                                const Spacer(),
                                                Icon(
                                                  Icons.north_east_rounded,
                                                  size: 16,
                                                  color: z.mint,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              l.label,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      )
                    else ...[
                      StudioPanel(
                        color: z.featurePanel,
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          onTap: pick,
                          leading: StudioGlyph(
                            StudioTab.language,
                            size: 32,
                            color: z.mint,
                          ),
                          title: Text(language!.label, style: sectionTitle),
                          subtitle: const Text('Dinlediğin dil'),
                          trailing: const Icon(Icons.expand_more),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Kanal, ülke veya tür ara…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Aramayı temizle',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                ),
                          filled: true,
                          fillColor: z.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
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
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in _LanguageFilter.values)
                              if (f != _LanguageFilter.favorites ||
                                  widget.library != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(f.label),
                                    selected: _filter == f,
                                    onSelected: (_) =>
                                        setState(() => _filter = f),
                                    selectedColor: z.amberSoft,
                                    labelStyle: TextStyle(
                                      color: _filter == f
                                          ? z.amber
                                          : z.textSecondary,
                                      fontWeight: _filter == f
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                    side: BorderSide(
                                      color: _filter == f
                                          ? z.amber.withAlpha(140)
                                          : z.border,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (loading) const LinearProgressIndicator(),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Notice(error!, retry: () => select(language!)),
                    ],
                    if (language != null && !loading && error == null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          _searchQuery.trim().isEmpty &&
                                  _filter == _LanguageFilter.all
                              ? 'Kanallar · ${stations.length}'
                              : 'Bulunan · ${filtered.length} / ${stations.length}',
                          style: sectionTitle,
                        ),
                      ),
                      if (filtered.isEmpty)
                        Notice(
                          _filter == _LanguageFilter.favorites
                              ? 'Bu dilde henüz favori kanalın yok. İstasyonların yanındaki kalbe dokunarak kaydedebilirsin.'
                              : _searchQuery.trim().isEmpty
                              ? 'Bu filtrede uygun canlı kanal bulunamadı.'
                              : 'Aramana uygun kanal bulunamadı.',
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (language != null &&
                !loading &&
                error == null &&
                filtered.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    final isActive =
                        audio.activeStation?.streamUrl == entry.url;
                    final isPlaying = isActive && audio.isPlaying;
                    final isError =
                        isActive && audio.status == RadioPlaybackStatus.error;
                    final isFav =
                        widget.library?.isFavorite(entry.url) ?? false;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 3,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isActive
                            ? z.amberSoft
                            : z.surfaceElevated,
                        child: Icon(
                          entry.spoken
                              ? Icons.mic_none_rounded
                              : Icons.radio_outlined,
                          color: isError
                              ? z.coral
                              : isActive
                              ? z.amber
                              : z.mint,
                        ),
                      ),
                      title: Text(
                        entry.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (entry.country.isNotEmpty)
                            findCountryByCode(entry.country)?.nameTr ??
                                entry.country,
                          entry.spoken ? 'Konuşma / haber' : language!.label,
                        ].join(' · '),
                        style: TextStyle(color: z.textSecondary),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.library != null)
                            IconButton(
                              tooltip: isFav
                                  ? 'Favorilerden çıkar'
                                  : 'Favorilere ekle',
                              icon: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isFav ? z.coral : z.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => _toggleFavorite(entry),
                            ),
                          Icon(
                            isPlaying
                                ? Icons.pause_circle_outline_rounded
                                : isActive
                                ? Icons.graphic_eq_rounded
                                : Icons.play_arrow_rounded,
                            color: isActive ? z.amber : z.textSecondary,
                          ),
                        ],
                      ),
                      onTap: () => listen(entry),
                    );
                  },
                ),
              )
            else
              const SliverPadding(padding: EdgeInsets.only(bottom: 26)),
          ],
        );
      },
    );
  }
}
