import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_brand.dart';
import '../core/app_strings.dart';
import '../data/countries.dart';
import '../data/fallback_stations.dart';
import '../models/game_models.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/radio_browser_service.dart';
import '../theme/app_theme.dart';
import '../utils/solar_terminator.dart';
import '../widgets/studio.dart';

class AtlasPage extends StatefulWidget {
  final GlobalAudioController audioController;
  final LibraryService library;
  final LeagueService? league;
  final RadioBrowserService? directory;
  final bool signedIn;

  const AtlasPage({
    super.key,
    required this.audioController,
    required this.library,
    this.league,
    this.directory,
    this.signedIn = false,
  });

  @override
  State<AtlasPage> createState() => _AtlasPageState();
}

class _AtlasPageState extends State<AtlasPage> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  late final bool _ownsDirectory = widget.directory == null;
  late final RadioBrowserService _directory =
      widget.directory ?? RadioBrowserService();

  Continent? _continentFilter;
  bool _onlyDiscovered = false;
  String _searchQuery = '';
  CountryMeta? _selectedCountry;
  List<StationItem> _stations = [];
  bool _loading = false;
  bool _tileError = false;
  String? _error;
  int _requestId = 0;

  @override
  void dispose() {
    _requestId++;
    _mapController.dispose();
    _searchController.dispose();
    if (_ownsDirectory) _directory.dispose();
    super.dispose();
  }

  List<CountryMeta> get _filteredCountries {
    final q = _searchQuery.trim().toLowerCase();
    return kCuratedCountries.where((c) {
      if (_onlyDiscovered && !widget.library.isCountryDiscovered(c.code)) {
        return false;
      }
      if (_continentFilter != null && c.continent != _continentFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        return c.nameTr.toLowerCase().contains(q) ||
            c.nameEn.toLowerCase().contains(q) ||
            c.code.toLowerCase() == q;
      }
      return true;
    }).toList();
  }

  Future<void> _selectCountry(CountryMeta country) async {
    final reqId = ++_requestId;
    final l = context.l10n;
    setState(() {
      _selectedCountry = country;
      _loading = true;
      _error = null;
      _stations = [];
    });
    try {
      _mapController.move(LatLng(country.lat, country.lng), 3.2);
    } catch (_) {
      // Harita henüz ilk kez yerleşmediyse sessizce geç.
    }
    try {
      final fetched = await _directory.fetchCandidateStationsForCountry(
        country,
        limit: 16,
      );
      final items = <StationItem>[
        ...fetched.map(
          (s) => StationItem.fromVerified(s, countryName: country.nameTr),
        ),
      ];
      if (items.isEmpty) {
        items.addAll(
          kFallbackStations
              .where((s) => s.countryCode == country.code)
              .map(
                (s) =>
                    StationItem.fromVerified(s, countryName: country.nameTr),
              ),
        );
      }
      if (!mounted || reqId != _requestId) return;
      setState(() {
        _stations = items;
        if (items.isEmpty) {
          _error = l.t(
            'Bu ülke için şu an canlı yayın bulunamadı.',
            'No live stations are available for this country right now.',
          );
        }
      });
    } catch (_) {
      if (!mounted || reqId != _requestId) return;
      setState(() {
        _error = l.t(
          'İstasyonlar alınamadı. İnternet bağlantını kontrol et.',
          'Could not load stations. Check your internet connection.',
        );
      });
    } finally {
      if (mounted && reqId == _requestId) {
        setState(() => _loading = false);
      }
    }
  }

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
      signedIn: widget.signedIn,
    );
  }

  Future<void> _teleportRandomCountry() async {
    final current = _selectedCountry?.code;
    final candidates = kCuratedCountries
        .where((c) => c.code != current)
        .toList();
    final undiscovered = candidates
        .where((c) => !widget.library.isCountryDiscovered(c.code))
        .toList();
    final pool = undiscovered.isNotEmpty ? undiscovered : candidates;
    if (pool.isEmpty) return;
    final chosen = pool[Random().nextInt(pool.length)];
    await _selectCountry(chosen);
  }

  Widget _zoomControlButton({
    required ZonaraPalette z,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18, color: z.textPrimary),
      );

  @override
  Widget build(BuildContext context) {
    final nowUtc = DateTime.now().toUtc();
    final nightPoly = computeNightPolygon(nowUtc);
    final terminatorCurve = computeTerminatorCurve(nowUtc);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.audioController, widget.library]),
      builder: (context, _) {
        final z = context.zonara;
        final l = context.l10n;
        final countries = _filteredCountries;
        const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
        final unvisitedDot = z.isDark
            ? const Color(0xFF5D7A72)
            : const Color(0xFF8AA49B);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Kicker(l.t('DÜNYA RADYO ATLASI', 'WORLD RADIO ATLAS')),
                    const SizedBox(height: 6),
                    Text(l.t('Atlas', 'Atlas'), style: heroTitle),
                    const SizedBox(height: 6),
                    Text(
                      l.t(
                        'Bir ülkeye dokun, o anki yerel saati ve canlı istasyonları keşfet.',
                        'Tap a country to explore its local time and live broadcasts.',
                      ),
                      style: TextStyle(color: z.textSecondary, fontSize: 15),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: l.t(
                          'Ülke ara (ör. Japonya, Brezilya)…',
                          'Search countries (e.g. Japan, Brazil)…',
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l.t('Temizle', 'Clear'),
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              avatar: Icon(
                                Icons.explore_rounded,
                                size: 17,
                                color: z.amber,
                              ),
                              label: Text(
                                l.t('Rastgele ülke', 'Random country'),
                              ),
                              backgroundColor: z.amberSoft,
                              side: BorderSide(color: z.amber.withAlpha(110)),
                              onPressed: _teleportRandomCountry,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(l.t('Tümü', 'All')),
                              selected:
                                  !_onlyDiscovered && _continentFilter == null,
                              onSelected: (_) => setState(() {
                                _onlyDiscovered = false;
                                _continentFilter = null;
                              }),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                l.t(
                                  'Keşfettiklerim (${widget.library.discoveredCount})',
                                  'Discovered (${widget.library.discoveredCount})',
                                ),
                              ),
                              selected: _onlyDiscovered,
                              onSelected: (_) => setState(() {
                                _onlyDiscovered = !_onlyDiscovered;
                                if (_onlyDiscovered) _continentFilter = null;
                              }),
                            ),
                          ),
                          for (final c in Continent.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(l.continentLabel(c)),
                                selected:
                                    !_onlyDiscovered && _continentFilter == c,
                                onSelected: (_) => setState(() {
                                  _onlyDiscovered = false;
                                  _continentFilter =
                                      _continentFilter == c ? null : c;
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 280,
                      decoration: BoxDecoration(
                        color: z.isDark
                            ? const Color(0xFF0E1726)
                            : const Color(0xFFD8E4EA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: z.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: const MapOptions(
                              initialCenter: LatLng(24.0, 14.0),
                              initialZoom: 1.55,
                              minZoom: 1.1,
                              maxZoom: 7.0,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: tileUrl,
                                userAgentPackageName: AppBrand.packageId,
                                tileBuilder: z.isDark
                                    ? (context, tileWidget, tile) =>
                                          ColorFiltered(
                                            colorFilter:
                                                const ColorFilter.matrix(
                                                  <double>[
                                                     0.459, -1.144, -0.115, 0, 216,
                                                    -0.349, -0.353, -0.118, 0, 233,
                                                    -0.349, -1.173,  0.702, 0, 229,
                                                     0.0,    0.0,    0.0,   1,   0,
                                                  ],
                                                ),
                                            child: tileWidget,
                                          )
                                    : null,
                                errorTileCallback: (_, __, ___) {
                                  if (mounted && !_tileError) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (mounted && !_tileError) {
                                        setState(() => _tileError = true);
                                      }
                                    });
                                  }
                                },
                              ),
                              PolygonLayer(
                                polygons: [
                                  Polygon(
                                    points: nightPoly,
                                    color: z.isDark
                                        ? Colors.black.withAlpha(80)
                                        : const Color(0xFF102925).withAlpha(42),
                                    borderStrokeWidth: 0,
                                  ),
                                ],
                              ),
                              PolylineLayer(
                                polylines: [
                                  Polyline(
                                    points: terminatorCurve,
                                    color: z.amber.withAlpha(110),
                                    strokeWidth: 1.2,
                                  ),
                                ],
                              ),
                              MarkerLayer(
                                markers: [
                                  for (final country in countries)
                                    Marker(
                                      point: LatLng(country.lat, country.lng),
                                      width: 30,
                                      height: 30,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _selectCountry(country),
                                        child: Tooltip(
                                          message: l.countryName(country),
                                          child: Center(
                                            child: Container(
                                              width:
                                                  _selectedCountry?.code ==
                                                          country.code
                                                      ? 20
                                                      : 12,
                                              height:
                                                  _selectedCountry?.code ==
                                                          country.code
                                                      ? 20
                                                      : 12,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color:
                                                    _selectedCountry?.code ==
                                                            country.code
                                                        ? z.amber
                                                        : widget.library
                                                              .isCountryDiscovered(
                                                                country.code,
                                                              )
                                                        ? z.emerald
                                                        : unvisitedDot,
                                                border: Border.all(
                                                  color: z.background,
                                                  width: 1.8,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: IgnorePointer(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 200),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: z.surface.withAlpha(220),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: z.border.withAlpha(160),
                                    ),
                                  ),
                                  child: Text(
                                    '© OpenStreetMap',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: z.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Material(
                              color: z.surface.withAlpha(220),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: z.border),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _zoomControlButton(
                                    z: z,
                                    icon: Icons.add_rounded,
                                    tooltip: l.t('Yakınlaş', 'Zoom in'),
                                    onPressed: () {
                                      try {
                                        final cam = _mapController.camera;
                                        _mapController.move(
                                          cam.center,
                                          min(7.0, cam.zoom + 0.8),
                                        );
                                      } catch (_) {}
                                    },
                                  ),
                                  Divider(
                                    height: 1,
                                    color: z.border,
                                    indent: 6,
                                    endIndent: 6,
                                  ),
                                  _zoomControlButton(
                                    z: z,
                                    icon: Icons.remove_rounded,
                                    tooltip: l.t('Uzaklaş', 'Zoom out'),
                                    onPressed: () {
                                      try {
                                        final cam = _mapController.camera;
                                        _mapController.move(
                                          cam.center,
                                          max(1.1, cam.zoom - 0.8),
                                        );
                                      } catch (_) {}
                                    },
                                  ),
                                  Divider(
                                    height: 1,
                                    color: z.border,
                                    indent: 6,
                                    endIndent: 6,
                                  ),
                                  _zoomControlButton(
                                    z: z,
                                    icon: Icons.my_location_rounded,
                                    tooltip: l.t('Görünümü sıfırla', 'Reset view'),
                                    onPressed: () {
                                      try {
                                        _mapController.move(
                                          const LatLng(24.0, 14.0),
                                          1.55,
                                        );
                                      } catch (_) {}
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_tileError)
                            Positioned(
                              top: 8,
                              left: 8,
                              right: 52,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: z.surface.withAlpha(235),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: z.border),
                                ),
                                child: Text(
                                  l.t(
                                    'Harita görselleri yüklenemedi. Aşağıdan ülke seçebilirsin.',
                                    'Map tiles could not load. You can still pick a country below.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: z.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _LegendDot(
                          color: z.emerald,
                          label: l.t('Keşfedildi', 'Discovered'),
                        ),
                        _LegendDot(
                          color: unvisitedDot,
                          label: l.t('Henüz dinlenmedi', 'Not visited yet'),
                        ),
                        _LegendDot(
                          color: z.amber,
                          label: l.t('Seçili', 'Selected'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: countries.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final c = countries[index];
                          final selected = _selectedCountry?.code == c.code;
                          return ChoiceChip(
                            avatar: Text(
                              c.flag,
                              style: const TextStyle(fontSize: 15),
                            ),
                            label: Text(l.countryName(c)),
                            selected: selected,
                            onSelected: (_) => _selectCountry(c),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_selectedCountry != null) ...[
                      Row(
                        children: [
                          Text(
                            _selectedCountry!.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.countryName(_selectedCountry!),
                                  style: sectionTitle,
                                ),
                                Text(
                                  '${l.continentLabel(_selectedCountry!.continent)} · ${l.t('Yerel saat', 'Local time')} ~${formatApproxLocalTime(_selectedCountry!.lng, nowUtc)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: z.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.library.isCountryDiscovered(
                            _selectedCountry!.code,
                          ))
                            Icon(
                              Icons.verified_rounded,
                              color: z.emerald,
                              size: 20,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_loading) const LinearProgressIndicator(),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Notice(
                        _error!,
                        retry: _selectedCountry != null
                            ? () => _selectCountry(_selectedCountry!)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_selectedCountry != null && !_loading && _stations.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
                sliver: SliverList.builder(
                  itemCount: _stations.length,
                  itemBuilder: (context, index) {
                    final item = _stations[index];
                    final active =
                        widget.audioController.activeStation?.streamUrl ==
                        item.streamUrl;
                    final playing = active && widget.audioController.isPlaying;
                    final fav = widget.library.isFavorite(item.streamUrl);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 2,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            active ? z.amberSoft : z.surfaceElevated,
                        child: Icon(
                          item.isSpoken
                              ? Icons.mic_rounded
                              : Icons.radio_rounded,
                          color: active ? z.amber : z.mint,
                        ),
                      ),
                      title: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (item.state.isNotEmpty) item.state,
                          if (item.tags.isNotEmpty) item.tags.take(2).join(', '),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: z.textSecondary, fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: fav
                                ? l.t('Favorilerden çıkar', 'Remove favorite')
                                : l.t('Favorilere ekle', 'Add to favorites'),
                            onPressed: () => widget.library.toggleFavorite(
                              item,
                              league: widget.league,
                              signedIn: widget.signedIn,
                            ),
                            icon: Icon(
                              fav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: fav ? z.coral : z.textSecondary,
                              size: 19,
                            ),
                          ),
                          Icon(
                            playing
                                ? Icons.pause_circle_outline_rounded
                                : Icons.play_arrow_rounded,
                            color: active ? z.amber : z.textSecondary,
                          ),
                        ],
                      ),
                      onTap: () => _playStation(item),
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

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(fontSize: 11.5, color: context.zonara.textSecondary),
      ),
    ],
  );
}
