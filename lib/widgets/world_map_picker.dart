import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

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
  LatLng? _pickedPoint;
  CountryMeta? _nearestCountry;

  @override
  void didUpdateWidget(covariant WorldMapPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealed && !widget.revealed) {
      _pickedPoint = null;
      _nearestCountry = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    final polylines = <Polyline>[];

    if (_pickedPoint != null) {
      markers.add(
        Marker(
          point: _pickedPoint!,
          width: 36,
          height: 36,
          child: const Icon(
            Icons.location_on_rounded,
            color: AppColors.amber,
            size: 34,
          ),
        ),
      );
    }

    if (widget.revealed && widget.actualLocation != null) {
      markers.add(
        Marker(
          point: widget.actualLocation!,
          width: 38,
          height: 38,
          child: const Icon(
            Icons.radio_rounded,
            color: AppColors.emerald,
            size: 32,
          ),
        ),
      );

      if (_pickedPoint != null) {
        polylines.add(
          Polyline(
            points: [_pickedPoint!, widget.actualLocation!],
            strokeWidth: 3.0,
            color: AppColors.amber,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 255,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: const LatLng(24.0, 14.0),
              initialZoom: 1.7,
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
              ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  -0.75, 0, 0, 0, 215,
                  0, -0.75, 0, 0, 222,
                  0, 0, -0.75, 0, 235,
                  0, 0, 0, 1, 0,
                ]),
                child: TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.radyoavcisi.app',
                ),
              ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                _pickedPoint == null
                    ? 'Haritada radyonun geldiği noktaya dokun'
                    : 'Seçilen bölge: ${_nearestCountry?.flag ?? ''} ${_nearestCountry?.nameTr ?? ''}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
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
              label: const Text('Tahmini Onayla'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.amber,
                foregroundColor: AppColors.background,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
