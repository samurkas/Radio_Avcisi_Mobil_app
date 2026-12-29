import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/countries.dart';
import '../models/language_station.dart';
import '../services/global_audio_service.dart';
import '../services/radio_audio_controller.dart';
import '../services/radio_browser_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class LanguagePage extends StatefulWidget {
  final RadioBrowserService? directory;
  final GlobalAudioController? audioController;
  const LanguagePage({super.key, this.directory, this.audioController});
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
  bool loading = false;
  int query = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    restore();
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
    final countryName = station.country.isNotEmpty
        ? (findCountryByCode(station.country)?.nameTr ?? station.country)
        : '';
    await audio.playListening(
      NowPlayingStation(
        name: station.name,
        streamUrl: station.url,
        countryLabel: countryName,
        subtitle: station.spoken ? 'Konuşma / haber' : (language?.label ?? ''),
        isSpoken: station.spoken,
      ),
    );
  }

  Future<void> pick() async {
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
                style: const TextStyle(color: AppColors.mint),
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
    if (q.isEmpty) return stations;
    return stations.where((entry) {
      final countryName =
          findCountryByCode(entry.country)?.nameTr.toLowerCase() ?? '';
      return entry.name.toLowerCase().contains(q) ||
          entry.country.toLowerCase().contains(q) ||
          countryName.contains(q) ||
          entry.tags.any((t) => t.contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredStations;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Kicker('DİNLEME PRATİĞİ'),
                  const SizedBox(height: 8),
                  const Text('Dil Atölyesi', style: heroTitle),
                  const SizedBox(height: 8),
                  const Text(
                    'Bir dil seç, arka planda kesintisiz dinleyerek kulağını geliştir.',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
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
                                                style: const TextStyle(
                                                  color: AppColors.amber,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 22,
                                                  letterSpacing: -1,
                                                ),
                                              ),
                                              const Spacer(),
                                              const Icon(
                                                Icons.north_east_rounded,
                                                size: 16,
                                                color: AppColors.mint,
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
                      color: const Color(0xff233d38),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        onTap: pick,
                        leading: const StudioGlyph(StudioTab.language, size: 32),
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
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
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
                        _searchQuery.trim().isEmpty
                            ? 'Kanallar · ${stations.length}'
                            : 'Bulunan · ${filtered.length} / ${stations.length}',
                        style: sectionTitle,
                      ),
                    ),
                    if (filtered.isEmpty)
                      Notice(
                        _searchQuery.trim().isEmpty
                            ? 'Bu dilde uygun canlı kanal bulunamadı. Başka bir dil seçebilirsin.'
                            : 'Aramana uygun kanal bulunamadı.',
                      ),
                  ],
                ],
              ),
            ),
          ),
          if (language != null && !loading && error == null && filtered.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final entry = filtered[index];
                  final isActive = audio.activeStation?.streamUrl == entry.url;
                  final isPlaying = isActive && audio.isPlaying;
                  final isError =
                      isActive && audio.status == RadioPlaybackStatus.error;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 3,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: isActive
                          ? AppColors.amberSoft
                          : AppColors.surfaceElevated,
                      child: Icon(
                        entry.spoken
                            ? Icons.mic_none_rounded
                            : Icons.radio_outlined,
                        color: isError
                            ? AppColors.coral
                            : isActive
                            ? AppColors.amber
                            : AppColors.mint,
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
                    ),
                    trailing: Icon(
                      isPlaying
                          ? Icons.pause_circle_outline_rounded
                          : isActive
                          ? Icons.graphic_eq_rounded
                          : Icons.play_arrow_rounded,
                      color: isActive
                          ? AppColors.amber
                          : AppColors.textSecondary,
                    ),
                    onTap: () => listen(entry),
                  );
                },
              ),
            )
          else
            const SliverPadding(padding: EdgeInsets.only(bottom: 26)),
        ],
      ),
    );
  }
}
