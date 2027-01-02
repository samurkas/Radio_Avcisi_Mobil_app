import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_brand.dart';
import '../core/app_strings.dart';
import '../models/game_models.dart';
import '../services/scoring_service.dart';
import '../theme/app_theme.dart';

class WorldMapPicker extends StatefulWidget {
  final bool revealed;
  final bool enabled;
  final LatLng? actualLocation;
  final CountryMeta? actualCountry;
  final void Function(LatLng guessedPoint, CountryMeta nearestCountry) onSubmitGuess;

  const WorldMapPicker({
    super.key,
    required this.revealed,
    required this.enabled,
    this.actualLocation,
    this.actualCountry,
    required this.onSubmitGuess,
  });

  @override
  State<WorldMapPicker> createState() => _WorldMapPickerState();
}

class _WorldMapPickerState extends State<WorldMapPicker> {
  final MapController _mapController = MapController();
  LatLng? _pickedPoint;
  CountryMeta? _nearestCountry;
  bool _tileError = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant WorldMapPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealed && !widget.revealed) {
      _pickedPoint = null;
      _nearestCountry = null;
      _tileError = false;
      _mapController.move(const LatLng(24.0, 14.0), 1.65);
    } else if (!oldWidget.revealed &&
        widget.revealed &&
        widget.actualLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pickedPoint != null) {
          final bounds = LatLngBounds.fromPoints([
            _pickedPoint!,
            widget.actualLocation!,
          ]);
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(42),
              maxZoom: 5.5,
            ),
          );
        } else {
          _mapController.move(widget.actualLocation!, 4.0);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    final markers = <Marker>[];
    final polylines = <Polyline>[];

    if (_pickedPoint != null) {
      markers.add(
        Marker(
          point: _pickedPoint!,
          width: 38,
          height: 38,
          child: Icon(
            Icons.location_on_rounded,
            color: z.amber,
            size: 34,
          ),
        ),
      );
    }

    if (widget.revealed && widget.actualLocation != null) {
      markers.add(
        Marker(
          point: widget.actualLocation!,
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: z.emerald.withAlpha(55),
              shape: BoxShape.circle,
              border: Border.all(color: z.emerald, width: 2),
            ),
            child: Icon(
              Icons.radio_rounded,
              color: z.emerald,
              size: 22,
            ),
          ),
        ),
      );

      if (_pickedPoint != null) {
        polylines.add(
          Polyline(
            points: [_pickedPoint!, widget.actualLocation!],
            strokeWidth: 3.0,
            color: z.amber,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 260,
          decoration: BoxDecoration(
            color: z.isDark ? const Color(0xFF0E1726) : const Color(0xFFD8E4EA),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: z.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(24.0, 14.0),
                  initialZoom: 1.65,
                  minZoom: 1.2,
                  maxZoom: 8.0,
                  onTap: (_, point) {
                    if (!widget.enabled || widget.revealed) return;
                    final nearest = ScoringService.findNearestCountry(
                      point.latitude,
                      point.longitude,
                    );
                    setState(() {
                      _pickedPoint = point;
                      _nearestCountry = nearest;
                    });
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: tileUrl,
                    userAgentPackageName: AppBrand.packageId,
                    tileBuilder: z.isDark
                        ? (context, tileWidget, tile) => ColorFiltered(
                              colorFilter: const ColorFilter.matrix(<double>[
                                 0.459, -1.144, -0.115, 0, 216,
                                -0.349, -0.353, -0.118, 0, 233,
                                -0.349, -1.173,  0.702, 0, 229,
                                 0.0,    0.0,    0.0,   1,   0,
                              ]),
                              child: tileWidget,
                            )
                        : null,
                    errorTileCallback: (_, __, ___) {
                      if (mounted && !_tileError) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && !_tileError) {
                            setState(() => _tileError = true);
                          }
                        });
                      }
                    },
                  ),
                  if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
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
                        border: Border.all(color: z.border.withAlpha(160)),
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
              if (_tileError)
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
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
                        'Harita görselleri yüklenemedi. İnternet bağlantını kontrol et.',
                        'Map tiles could not load. Check your internet connection.',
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
        Row(
          children: [
            Expanded(
              child: Text(
                _pickedPoint == null
                    ? l.t(
                        'Haritada radyonun geldiği noktaya dokun',
                        'Tap where this broadcast is coming from',
                      )
                    : l.t(
                        'Seçilen bölge: ${_nearestCountry?.flag ?? ''} ${_nearestCountry != null ? l.countryName(_nearestCountry!) : ''}',
                        'Selected region: ${_nearestCountry?.flag ?? ''} ${_nearestCountry != null ? l.countryName(_nearestCountry!) : ''}',
                      ),
                style: TextStyle(
                  color: z.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: (widget.enabled &&
                      !widget.revealed &&
                      _pickedPoint != null &&
                      _nearestCountry != null)
                  ? () => widget.onSubmitGuess(_pickedPoint!, _nearestCountry!)
                  : null,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(l.t('Tahmini Onayla', 'Submit Guess')),
              style: FilledButton.styleFrom(
                backgroundColor: z.amber,
                foregroundColor: z.ink,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
