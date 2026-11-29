import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/countries.dart';
import '../models/language_station.dart';
import '../services/radio_audio_controller.dart';
import '../services/radio_browser_service.dart';
import '../services/storage_service.dart';
import '../services/stream_validator_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class LanguagePage extends StatefulWidget {
  final RadioBrowserService? directory;
  const LanguagePage({super.key, this.directory});
  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage>
    with WidgetsBindingObserver {
  late final directory = widget.directory ?? RadioBrowserService();
  final probe = StreamValidatorService();
  RadioAudioController? audio;
  StudyLanguage? language;
  LanguageStation? active;
  List<LanguageStation> stations = [];
  bool loading = false, tuning = false;
  int query = 0, play = 0;
  String? error, playerError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      audio?.setForeground(state == AppLifecycleState.resumed);
  @override
  void dispose() {
    query++;
    play++;
    WidgetsBinding.instance.removeObserver(this);
    audio?.dispose();
    directory.dispose();
    super.dispose();
  }

  Future<void> select(StudyLanguage next) async {
    final request = ++query;
    ++play;
    final stopping = audio?.stop();
    setState(() {
      language = next;
      stations = [];
      active = null;
      error = null;
      playerError = null;
      tuning = false;
      loading = true;
    });
    try {
      await stopping;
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
    final request = ++play;
    final player = audio ??= RadioAudioController();
    player.onUnexpectedPlaybackFailure = () {
      if (mounted) {
        setState(
          () => playerError =
              'Yayın kesildi. Tekrar oynatabilir veya başka bir kanal seçebilirsin.',
        );
      }
    };
    if (active?.url == station.url && player.isPlaying) {
      await player.pause();
      if (mounted) setState(() {});
      return;
    }
    setState(() {
      active = station;
      playerError = null;
      tuning = true;
    });
    try {
      await player.stop();
      if (!mounted || request != play) return;
      final ok = await probe.validateStream(station.url);
      if (!mounted || request != play) return;
      if (!ok) throw StateError('Yayın yanıt vermedi.');
      final prefs = await StorageService().loadStats();
      if (!mounted || request != play) return;
      await player.setVolume(prefs.volume);
      if (!mounted || request != play) return;
      if (!await player.playUrl(station.url)) {
        throw StateError('Ses açılamadı.');
      }
    } catch (_) {
      if (mounted && request == play) {
        setState(
          () => playerError =
              'Bu kanal şu anda çalmıyor. Başka bir kanal seçebilir veya tekrar deneyebilirsin.',
        );
      }
    } finally {
      if (mounted && request == play) setState(() => tuning = false);
    }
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

  @override
  Widget build(BuildContext context) => ListView(
    padding: studioPadding,
    children: [
      const Kicker('DİNLEME PRATİĞİ'),
      const SizedBox(height: 8),
      const Text('Dil Atölyesi', style: heroTitle),
      const SizedBox(height: 8),
      const Text(
        'Bir dil seç, o dilde yayın yapan radyoları dinle.',
        style: TextStyle(
          fontSize: 16,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 16),
      if (language == null) ...[
        const SizedBox(height: 1),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 300 ? 2 : 1;
            final width = (box.maxWidth - 10 * (columns - 1)) / columns;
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
                            crossAxisAlignment: CrossAxisAlignment.start,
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
        ),
      ] else ...[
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
        const SizedBox(height: 16),
      ],
      if (active != null && audio != null) ...[
        AnimatedBuilder(
          animation: audio!,
          builder: (ctx, _) => StudioPanel(
            child: Row(
              children: [
                const Icon(Icons.graphic_eq, color: AppColors.amber, size: 33),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Kicker(
                        tuning || audio!.isTuning
                            ? 'BAĞLANIYOR'
                            : audio!.isPlaying
                            ? 'ŞİMDİ ÇALIYOR'
                            : 'SEÇİLİ YAYIN',
                      ),
                      const SizedBox(height: 3),
                      Text(
                        active!.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: audio!.isPlaying ? 'Duraklat' : 'Oynat',
                  onPressed: tuning ? null : () => listen(active!),
                  icon: Icon(audio!.isPlaying ? Icons.pause : Icons.play_arrow),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (playerError != null) Notice(playerError!),
      if (loading) const LinearProgressIndicator(),
      if (error != null) Notice(error!, retry: () => select(language!)),
      if (language != null && !loading && error == null) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text('Kanallar · ${stations.length}', style: sectionTitle),
        ),
        if (stations.isEmpty)
          const Notice(
            'Bu dilde uygun canlı kanal bulunamadı. Başka bir dil seçebilirsin.',
          ),
        for (final entry in stations)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 2,
              vertical: 3,
            ),
            leading: CircleAvatar(
              backgroundColor: AppColors.surfaceElevated,
              child: Icon(
                entry.spoken ? Icons.mic_none_rounded : Icons.radio_outlined,
                color: AppColors.mint,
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
                  findCountryByCode(entry.country)?.nameTr ?? entry.country,
                entry.spoken ? 'Konuşma / haber' : language!.label,
              ].join(' · '),
            ),
            trailing: Icon(
              entry.url == active?.url
                  ? Icons.graphic_eq
                  : Icons.play_arrow_rounded,
              color: entry.url == active?.url
                  ? AppColors.amber
                  : AppColors.textSecondary,
            ),
            onTap: () => listen(entry),
          ),
      ],
    ],
  );
}
