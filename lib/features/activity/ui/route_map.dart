import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../gps/gps_core.dart';

/// OpenStreetMap view of a route. With [follow] the map keeps the latest
/// point in view (live tracking); otherwise it fits the whole route.
class RouteMap extends StatefulWidget {
  const RouteMap({super.key, required this.points, this.follow = false, this.height = 260});

  final List<RoutePoint> points;
  final bool follow;
  final double height;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  final _controller = MapController();
  bool _ready = false;

  List<LatLng> get _latLngs => [for (final p in widget.points) LatLng(p.lat, p.lon)];

  @override
  void didUpdateWidget(RouteMap old) {
    super.didUpdateWidget(old);
    if (widget.follow && _ready && widget.points.isNotEmpty) {
      final last = widget.points.last;
      final zoom = _controller.camera.zoom;
      _controller.move(LatLng(last.lat, last.lon), zoom < 14 ? 16 : zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pts = _latLngs;
    final MapOptions options;
    if (pts.length >= 2 && !widget.follow) {
      options = MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(pts),
          padding: const EdgeInsets.all(36),
          maxZoom: 18,
        ),
        onMapReady: () => _ready = true,
      );
    } else {
      options = MapOptions(
        initialCenter: pts.isNotEmpty ? pts.last : const LatLng(20.5937, 78.9629),
        initialZoom: pts.isNotEmpty ? 16 : 4,
        onMapReady: () => _ready = true,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        child: FlutterMap(
          mapController: _controller,
          options: options,
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.myhealth360.my_health_360',
            ),
            if (pts.length >= 2)
              PolylineLayer(polylines: [
                Polyline(points: pts, strokeWidth: 5, color: AppColors.emerald),
              ]),
            if (pts.isNotEmpty)
              MarkerLayer(markers: [
                Marker(
                  point: pts.first,
                  width: 22,
                  height: 22,
                  child: const Icon(Icons.circle, color: AppColors.cyan, size: 18),
                ),
                if (pts.length >= 2)
                  Marker(
                    point: pts.last,
                    width: 30,
                    height: 30,
                    child: Icon(widget.follow ? Icons.my_location : Icons.flag,
                        color: widget.follow ? AppColors.blue : Colors.redAccent, size: 26),
                  ),
              ]),
            // flutter_map still reads the old Material theme internally; the
            // bridge supplies it. Remove once flutter_map moves to material_ui.
            // ignore: deprecated_member_use
            MaterialUiCompatibilityBridge(
              child: SimpleAttributionLayer(
                alignment: Alignment.bottomLeft,
                builder: (_) => const Text('OpenStreetMap contributors'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
