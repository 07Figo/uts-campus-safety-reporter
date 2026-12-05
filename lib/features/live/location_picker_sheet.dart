import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../preview/preview_theme.dart';
import 'device_location.dart';

/// Default map centre when no location is known yet (UTS campus, Sibu).
const GeoPoint kCampusCentre = (latitude: 2.3150, longitude: 111.8300);

/// "Choose on map": a bottom sheet in the same style as the demo sheet, with a
/// map the student taps to drop a pin. Returns null if cancelled.
Future<GeoPoint?> showLocationPickerSheet(BuildContext context,
    {GeoPoint? initial}) {
  return showModalBottomSheet<GeoPoint>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AdaptivePalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _LocationPicker(initial: initial),
  );
}

class _LocationPicker extends StatefulWidget {
  const _LocationPicker({this.initial});
  final GeoPoint? initial;

  @override
  State<_LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<_LocationPicker> {
  LatLng? _pin;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null) _pin = LatLng(i.latitude, i.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final centre = _pin ?? LatLng(kCampusCentre.latitude, kCampusCentre.longitude);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 4, 24, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.map_outlined, color: AdaptivePalette.navy, size: 32),
          const SizedBox(height: 12),
          Text(
            'Choose a location',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AdaptivePalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _pin == null
                ? 'Tap the map where the issue is.'
                : 'Pin placed. Tap again to move it.',
            style: TextStyle(color: AdaptivePalette.muted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .42,
              child: FlutterMap(
                key: const Key('live-location-map'),
                options: MapOptions(
                  initialCenter: centre,
                  initialZoom: 17,
                  onTap: (_, point) => setState(() => _pin = point),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'my.edu.uts.campus_safety_reporter',
                  ),
                  if (_pin != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pin!,
                          width: 44,
                          height: 44,
                          alignment: Alignment.topCenter,
                          child: Icon(Icons.location_on,
                              color: AdaptivePalette.navy, size: 44),
                        ),
                      ],
                    ),
                  // OpenStreetMap tile usage requires visible attribution.
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      color: Colors.white.withValues(alpha: .8),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: const Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 10, color: Colors.black87),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('confirm-live-map-pin'),
            onPressed: _pin == null
                ? null
                : () => Navigator.of(context)
                    .pop((latitude: _pin!.latitude, longitude: _pin!.longitude)),
            style: FilledButton.styleFrom(
              backgroundColor: AdaptivePalette.heroNavy,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Use this location'),
          ),
        ],
      ),
    );
  }
}
