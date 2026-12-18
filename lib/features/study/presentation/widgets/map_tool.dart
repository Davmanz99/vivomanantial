import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../domain/study_place.dart';
import '../../domain/study_resources.dart';
import '../providers/study_providers.dart';
import 'study_sources.dart';

/// The Digital Atlas of the Roman Empire, drawn between these two zooms.
const _tiles = 'https://dh.gu.se/tiles/imperium/{z}/{x}/{y}.png';
const _minZoom = 4.0;
const _maxZoom = 11.0;

/// Where the map opens when a chapter names nowhere.
const _jerusalem = LatLng(31.78, 35.23);

/// Not the theme's colours: the map under them is the same in light and dark.
const _ink = Color(0xFF1F1A17);
const _certaintyColors = {
  PlaceCertainty.established: Color(0xFF1B5E20),
  PlaceCertainty.probable: Color(0xFFB45309),
  PlaceCertainty.disputed: Color(0xFFB3261E),
};

/// The places of the open chapter — or one of the great journeys — over a map
/// of the ancient world.
class MapTool extends ConsumerStatefulWidget {
  const MapTool({super.key});

  @override
  ConsumerState<MapTool> createState() => _MapToolState();
}

class _MapToolState extends ConsumerState<MapTool> {
  final _controller = MapController();

  /// The journey on show, or `null` for the chapter's own places.
  String? _routeId;
  BiblePlace? _selected;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(BiblePlace place) {
    setState(() => _selected = place);
    final zoom = _controller.camera.zoom;
    _controller.move(LatLng(place.latitude, place.longitude), zoom < 7 ? 7 : zoom);
  }

  @override
  Widget build(BuildContext context) {
    final at = ref.watch(studyPlaceProvider);
    ref.listen(studyPlaceProvider, (before, now) {
      if (before?.chapterLabel != now.chapterLabel) {
        setState(() {
          _routeId = null;
          _selected = null;
        });
      }
    });

    return AsyncValueView(
      value: ref.watch(bibleAtlasProvider),
      data: (context, atlas) {
        final route = atlas.routes.where((route) => route.id == _routeId).firstOrNull;
        final stops = route?.stops ?? const <RouteStop>[];
        final places = route == null
            ? atlas.placesIn(at.bookNumber, at.chapter)
            : {for (final stop in stops) stop.place}.toList();
        final selected = places.contains(_selected) ? _selected : null;

        return Column(
          children: [
            _RoutePicker(
              atlas: atlas,
              at: at,
              routeId: route?.id,
              onChanged: (id) => setState(() {
                _routeId = id;
                _selected = null;
              }),
            ),
            Expanded(
              flex: 3,
              child: _Atlas(
                // A map of its own for each set of places, framed on them.
                key: ValueKey('${at.chapterLabel}-${route?.id}'),
                controller: _controller,
                places: places,
                stops: stops,
                selected: selected,
                onSelect: _select,
              ),
            ),
            Expanded(
              flex: 2,
              child: _PlaceList(
                at: at,
                route: route,
                places: places,
                selected: selected,
                onSelect: _select,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RoutePicker extends StatelessWidget {
  const _RoutePicker({
    required this.atlas,
    required this.at,
    required this.routeId,
    required this.onChanged,
  });

  final BibleAtlas atlas;
  final StudyPlace at;
  final String? routeId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    // The journeys this chapter belongs to come first.
    final here = atlas.routes.where((r) => r.passesThrough(at.bookNumber, at.chapter)).toSet();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: Text('Lugares de ${at.chapterLabel}'),
            selected: routeId == null,
            onSelected: (_) => onChanged(null),
          ),
          for (final route in {...here, ...atlas.routes}) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              avatar: here.contains(route) && routeId != route.id
                  ? const Icon(Icons.route, size: 18)
                  : null,
              label: Text(route.title),
              tooltip: route.citation,
              selected: routeId == route.id,
              onSelected: (_) => onChanged(route.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _Atlas extends StatefulWidget {
  const _Atlas({
    required this.controller,
    required this.places,
    required this.stops,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final MapController controller;
  final List<BiblePlace> places;
  final List<RouteStop> stops;
  final BiblePlace? selected;
  final ValueChanged<BiblePlace> onSelect;

  @override
  State<_Atlas> createState() => _AtlasState();
}

class _AtlasState extends State<_Atlas> {
  /// Frames every place, with room on the right for the names.
  late final CameraFit? _fit = widget.places.isEmpty
      ? null
      : CameraFit.coordinates(
          coordinates: [
            for (final place in widget.places) LatLng(place.latitude, place.longitude),
          ],
          padding: const EdgeInsets.fromLTRB(32, 36, 120, 36),
          maxZoom: 9,
          minZoom: _minZoom,
        );

  @override
  void initState() {
    super.initState();
    // The controller outlives each map and keeps the camera of the last one,
    // which wins over [MapOptions.initialCameraFit].
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_fit case final fit?) {
        widget.controller.fitCamera(fit);
      } else {
        widget.controller.move(_jerusalem, 7);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final stops = widget.stops;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: _jerusalem,
        initialZoom: 7,
        initialCameraFit: _fit,
        minZoom: _minZoom,
        maxZoom: _maxZoom,
        backgroundColor: const Color(0xFFE8E4D8),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: _tiles,
          minNativeZoom: _minZoom.toInt(),
          maxNativeZoom: _maxZoom.toInt(),
          userAgentPackageName: 'vivo_manantial',
        ),
        if (stops.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [
                  for (final stop in stops) LatLng(stop.place.latitude, stop.place.longitude),
                ],
                strokeWidth: 3,
                color: const Color(0xCC7B1E1E),
                pattern: StrokePattern.dashed(segments: const [10, 6]),
              ),
            ],
          ),
        _PlaceMarkers(
          places: widget.places,
          selected: widget.selected,
          onSelect: widget.onSelect,
        ),
        _ZoomButtons(controller: controller),
        SimpleAttributionLayer(
          backgroundColor: Colors.white70,
          foregroundColor: _ink,
          builder: (context) => GestureDetector(
            onTap: () => showStudySources(context),
            child: const Text('Mapa: DARE, CC BY 4.0', style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}

/// The dots, and as many of their names as fit without covering each other.
class _PlaceMarkers extends StatelessWidget {
  const _PlaceMarkers({required this.places, required this.selected, required this.onSelect});

  static const _width = 170.0;
  static const _height = 26.0;

  final List<BiblePlace> places;
  final BiblePlace? selected;
  final ValueChanged<BiblePlace> onSelect;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final taken = <Rect>[];
    final named = <BiblePlace>{};
    for (final place in {if (selected case final place?) place, ...places}) {
      final at = camera.latLngToScreenOffset(LatLng(place.latitude, place.longitude));
      final box = Rect.fromLTWH(at.dx - 9, at.dy - 11, 34 + place.name.length * 7.5, 22);
      if (taken.any(box.overlaps)) continue;
      taken.add(box);
      named.add(place);
    }

    return MarkerLayer(
      markers: [
        // The named ones last, so no bare dot is drawn over a name.
        for (final place in [
          ...places.where((place) => !named.contains(place)),
          ...named,
        ])
          Marker(
            point: LatLng(place.latitude, place.longitude),
            width: named.contains(place) ? _width : 18,
            height: _height,
            // The dot, not the middle of the name, sits on the place.
            alignment: named.contains(place)
                ? const Alignment(1 - 2 * 9 / _width, 0)
                : Alignment.center,
            child: _Dot(
              place: place,
              named: named.contains(place),
              selected: place == selected,
              onTap: () => onSelect(place),
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.place,
    required this.named,
    required this.selected,
    required this.onTap,
  });

  final BiblePlace place;
  final bool named;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _certaintyColors[place.certainty],
        border: Border.all(color: Colors.white, width: selected ? 4 : 2.5),
        boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black45)],
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: !named
              ? Tooltip(message: place.name, child: dot)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    dot,
                    const SizedBox(width: 3),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: selected ? 1 : 0.88),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          place.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({required this.controller});

  final MapController controller;

  @override
  Widget build(BuildContext context) {
    void zoom(double by) {
      final camera = controller.camera;
      controller.move(camera.center, (camera.zoom + by).clamp(_minZoom, _maxZoom));
    }

    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              icon: const Icon(Icons.add),
              tooltip: 'Acercar',
              onPressed: () => zoom(1),
            ),
            IconButton.filledTonal(
              icon: const Icon(Icons.remove),
              tooltip: 'Alejar',
              onPressed: () => zoom(-1),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceList extends StatelessWidget {
  const _PlaceList({
    required this.at,
    required this.route,
    required this.places,
    required this.selected,
    required this.onSelect,
  });

  final StudyPlace at;
  final BibleRoute? route;
  final List<BiblePlace> places;
  final BiblePlace? selected;
  final ValueChanged<BiblePlace> onSelect;

  Widget _row(BuildContext context, BiblePlace place, String detail) {
    final proposals = place.proposals > 1 ? ' · ${place.proposals} propuestas' : '';
    return ListTile(
      dense: true,
      selected: place == selected,
      leading: Icon(Icons.circle, size: 14, color: _certaintyColors[place.certainty]),
      minLeadingWidth: 16,
      title: Text(
        place.name,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      subtitle: Text('$detail · ${place.certainty.label}$proposals'),
      trailing: IconButton(
        icon: const Icon(Icons.open_in_new, size: 18),
        tooltip: 'Ver sus fuentes en OpenBible.info',
        onPressed: () => launchUrl(place.sourceUrl),
      ),
      onTap: () => onSelect(place),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
      fontSize: 12.5,
      height: 1.45,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final journey = route;

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
      children: [
        if (journey != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Paradas en el orden de ${journey.citation}. La línea las une en recto: no es el '
              'camino exacto que siguieron.',
              style: muted,
            ),
          ),
          for (final (index, stop) in journey.stops.indexed)
            _row(context, stop.place, '${index + 1}.ª parada · ${placeOfCode(stop.verse)!.label}'),
        ] else if (places.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('${at.chapterLabel} no menciona lugares que se puedan ubicar.'),
          )
        else
          for (final place in places)
            _row(context, place, 'v. ${place.versesIn(at.bookNumber, at.chapter).join(', ')}'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'El fondo muestra el mundo romano; en épocas anteriores, los nombres y las fronteras '
            'eran otros.',
            style: muted,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: StudySourceNote('Ubicaciones: OpenBible.info. Mapa: DARE'),
        ),
      ],
    );
  }
}
