import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/game.dart';
import '../core/seed_data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// Map tiles: CARTO's free basemap is fine for testing. For a public launch use a keyed provider.
const mapTilesUrl = 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final _api = context.read<AppState>().api;
  final _map = MapController();
  final _search = TextEditingController();
  List<Bin> _bins = [];
  String _filter = 'all';
  bool _onlySpace = false;
  Bin? _sel;
  LatLng? _me;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _locate(fly: false);
  }

  Future<void> _load() async {
    try {
      final b = await _api.bins();
      if (mounted) setState(() => _bins = b);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _locate({bool fly = true}) async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && fly) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (fly && mounted) toast(context, 'Allow location in Settings to see where you are.');
        return;
      }
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 15)));
      if (!mounted) return;
      setState(() => _me = LatLng(p.latitude, p.longitude));
      if (fly) _map.move(_me!, 16);
    } catch (_) {
      if (fly && mounted) toast(context, 'Could not find your location.');
    }
  }

  List<Bin> get _shown {
    final q = _search.text.trim().toLowerCase();
    return _bins
        .where((b) =>
            (_filter == 'all' || b.material == _filter) &&
            (!_onlySpace || b.status != 'full') &&
            (q.isEmpty || b.name.toLowerCase().contains(q) || '${b.number}'.contains(q)))
        .toList();
  }

  Future<void> _report() async {
    setState(() => _busy = true);
    try {
      await _api.reportFull(_sel!.id);
      final up = _sel!.copyWith(reportCount: _sel!.reportCount + 1);
      setState(() {
        _bins = [for (final b in _bins) b.id == up.id ? up : b];
        _sel = up;
      });
      if (mounted) toast(context, "Thanks! If the team confirms it's full, you get +$reportBonus pts.");
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Column(children: [
      Expanded(
        child: Stack(children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: const LatLng(mapStartLat, mapStartLng),
              initialZoom: 15,
              backgroundColor: const Color(0xFFE8E8E2),
              onTap: (tapPosition, point) => setState(() => _sel = null),
            ),
            children: [
              TileLayer(urlTemplate: mapTilesUrl, subdomains: const ['a', 'b', 'c', 'd'], userAgentPackageName: 'app.bingo.recycle', retinaMode: true),
              MarkerLayer(markers: [
                if (_me != null)
                  Marker(
                    point: _me!,
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: C.plastic,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: const [BoxShadow(color: Color(0x332F6BE0), spreadRadius: 10)],
                        ),
                      ),
                    ),
                  ),
                for (final b in _shown)
                  Marker(
                    point: LatLng(b.lat, b.lng),
                    width: 44,
                    height: 52,
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _sel = b);
                        _map.move(LatLng(b.lat, b.lng), _map.camera.zoom);
                      },
                      child: _Pin(b, selected: _sel?.id == b.id),
                    ),
                  ),
              ]),
              const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors · CARTO')]),
            ],
          ),
          Positioned(
            top: top + 12,
            left: 14,
            right: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 2))],
                ),
                child: Row(children: [
                  const Icon(Icons.search_rounded, color: C.ink2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'Find a bin', border: InputBorder.none, isDense: true),
                    ),
                  ),
                  Container(width: 1, height: 26, color: C.line),
                  IconButton(
                    tooltip: 'Only bins with space',
                    onPressed: () => setState(() => _onlySpace = !_onlySpace),
                    icon: Icon(Icons.tune_rounded, color: _onlySpace ? C.glass : C.ink),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  Chip2('All', on: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                  for (final m in materials.values) ...[
                    const SizedBox(width: 8),
                    Chip2(m.label, on: _filter == m.id, dot: Color(m.color), onTap: () => setState(() => _filter = m.id)),
                  ],
                  if (_onlySpace) ...[const SizedBox(width: 8), Chip2('Has space', on: false, onTap: () => setState(() => _onlySpace = false))],
                ]),
              ),
            ]),
          ),
          if (_sel == null)
            Positioned(
              right: 14,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: 'locate',
                backgroundColor: Colors.white,
                foregroundColor: C.ink,
                shape: const CircleBorder(),
                onPressed: _locate,
                child: const Icon(Icons.my_location_rounded),
              ),
            ),
        ]),
      ),
      if (_sel != null) _BinPanel(bin: _sel!, me: _me, busy: _busy, onReport: _report),
    ]);
  }
}

class _Pin extends StatelessWidget {
  final Bin bin;
  final bool selected;
  const _Pin(this.bin, {required this.selected});
  @override
  Widget build(BuildContext context) {
    final c = materialColor(bin.material);
    return AnimatedScale(
      scale: selected ? 1.2 : 1,
      alignment: Alignment.bottomCenter,
      duration: const Duration(milliseconds: 150),
      child: Stack(clipBehavior: Clip.none, children: [
        Icon(Icons.location_on, size: 50, color: c, shadows: const [Shadow(color: Color(0x40000000), blurRadius: 4)]),
        Positioned(
          left: 15,
          top: 10,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Icon(materialIcon(bin.material), size: 13, color: c),
          ),
        ),
        if (bin.reportCount > 0)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              width: 15,
              height: 15,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
              child: const Text('!', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }
}

class _BinPanel extends StatelessWidget {
  final Bin bin;
  final LatLng? me;
  final bool busy;
  final VoidCallback onReport;
  const _BinPanel({required this.bin, required this.me, required this.busy, required this.onReport});

  String _emptied() {
    final d = bin.lastEmptiedAt;
    if (d == null) return '';
    final days = DateTime.now().difference(d).inDays;
    return days <= 0 ? 'Emptied today' : days == 1 ? 'Emptied yesterday' : 'Emptied $days days ago';
  }

  @override
  Widget build(BuildContext context) {
    final fill = bin.fill.clamp(0.0, 1.0).toDouble();
    final (status, color) = bin.status == 'full'
        ? ('Full', C.red)
        : fill >= 0.5
            ? ('Filling up', const Color(0xFFC9A000))
            : ('Has space', C.green);
    final parts = [
      materials[bin.material]?.label ?? '',
      if (me != null) formatDistance(distanceM(me!.latitude, me!.longitude, bin.lat, bin.lng)),
      if (bin.hours.isNotEmpty) bin.hours,
    ];
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(5)))),
        const SizedBox(height: 12),
        Row(children: [
          BinIcon(bin.material),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(bin.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              Text(parts.join(', '), style: small),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13))),
          Text(_emptied(), style: small),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i < (fill * 4).ceil() ? (bin.status == 'full' ? C.red : C.sun) : C.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Text(
          bin.reportCount > 0
              ? '${bin.reportCount} ${bin.reportCount > 1 ? 'people' : 'person'} reported it full. If the team confirms, you get +$reportBonus pts for reporting.'
              : 'Bin full? Report it. If the team confirms, you get +$reportBonus pts.',
          style: small,
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Btn('Directions', kind: BtnKind.outline, height: 46, onPressed: () {
              launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${bin.lat},${bin.lng}&travelmode=walking'),
                  mode: LaunchMode.externalApplication);
            }),
          ),
          const SizedBox(width: 10),
          Expanded(child: Btn('Report full', height: 46, busy: busy, onPressed: onReport)),
        ]),
      ]),
    );
  }
}
