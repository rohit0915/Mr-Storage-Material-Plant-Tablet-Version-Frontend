import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controller/logistics_form_controller.dart';

class LogisticsLocationMap extends StatefulWidget {
  const LogisticsLocationMap({
    super.key,
    required this.coordinates,
    required this.onSelected,
  });
  final TextEditingController coordinates;
  final void Function(double latitude, double longitude) onSelected;
  @override
  State<LogisticsLocationMap> createState() => _LogisticsLocationMapState();
}

class _LogisticsLocationMapState extends State<LogisticsLocationMap> {
  final _map = MapController();
  bool _ready = false;
  LatLng? _point;

  LatLng? _readPoint() {
    final gps = LogisticsFormController.coordinates(widget.coordinates.text);
    return gps == null ? null : LatLng(gps['lat']!, gps['lng']!);
  }

  @override
  void initState() {
    super.initState();
    _point = _readPoint();
    widget.coordinates.addListener(_changed);
  }

  void _changed() {
    final point = _readPoint();
    if (point == _point) return;
    setState(() => _point = point);
    if (_ready && point != null) {
      _map.move(point, _map.camera.zoom < 10 ? 14 : _map.camera.zoom);
    }
  }

  @override
  void dispose() {
    widget.coordinates.removeListener(_changed);
    _map.dispose();
    super.dispose();
  }

  void _zoom(double delta) {
    if (_ready) {
      _map.move(_map.camera.center, (_map.camera.zoom + delta).clamp(2, 19));
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 320,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              // A neutral US viewport, not an address stored in the form.
              initialCenter: _point ?? const LatLng(39.5, -98.35),
              initialZoom: _point == null ? 3 : 14,
              minZoom: 2,
              maxZoom: 19,
              onMapReady: () => _ready = true,
              onTap: (_, point) =>
                  widget.onSelected(point.latitude, point.longitude),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'steel_building_plant_panel',
                maxNativeZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  if (_point != null)
                    Marker(
                      point: _point!,
                      width: 42,
                      height: 42,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.red,
                        size: 42,
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 8,
            left: 8,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  _point == null
                      ? 'Tap the map to select a location'
                      : 'Tap to move the location pin',
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Zoom in',
                    onPressed: () => _zoom(1),
                    icon: const Icon(Icons.add),
                  ),
                  IconButton(
                    tooltip: 'Zoom out',
                    onPressed: () => _zoom(-1),
                    icon: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Material(
              color: Colors.white.withValues(alpha: 0.9),
              child: InkWell(
                onTap: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
