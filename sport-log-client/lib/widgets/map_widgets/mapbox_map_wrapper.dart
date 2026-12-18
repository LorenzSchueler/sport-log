import 'dart:async';

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:material_ui/material_ui.dart' hide Route;
import 'package:provider/provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/helpers/lat_lng.dart';
import 'package:sport_log/helpers/location_utils.dart';
import 'package:sport_log/helpers/map_controller.dart';
import 'package:sport_log/helpers/pointer.dart';
import 'package:sport_log/models/cardio/route.dart';
import 'package:sport_log/settings.dart';
import 'package:sport_log/widgets/map_widgets/add_location_button.dart';
import 'package:sport_log/widgets/map_widgets/current_location_button.dart';
import 'package:sport_log/widgets/map_widgets/map_ready_callback.dart';
import 'package:sport_log/widgets/map_widgets/map_styles_button.dart';
import 'package:sport_log/widgets/map_widgets/select_route_button.dart';
import 'package:sport_log/widgets/map_widgets/set_north_button.dart';
import 'package:sport_log/widgets/map_widgets/slope_legend.dart';
import 'package:sport_log/widgets/map_widgets/toggle_center_location_button.dart';
import 'package:sport_log/widgets/map_widgets/toggle_fullscreen_button.dart';
import 'package:sport_log/widgets/map_widgets/zoom_map_button.dart';
import 'package:sport_log/widgets/provider_consumer.dart';

class MapboxMapWrapper extends StatefulWidget {
  const MapboxMapWrapper({
    required this.showFullscreenButton,
    required this.showMapStylesButton,
    required this.showSelectRouteButton,
    required this.showSetNorthButton,
    required this.showZoomButtons,
    required this.showCurrentLocationButton,
    required this.showCenterLocationButtonWhenEnabled,
    required this.showCenterLocationButtonAlways,
    required this.showAddLocationButton,
    this.showOverlays = true,
    this.buttonTopOffset = 0,
    this.topLeftOverlay,
    this.onFullscreenToggle,
    this.onCenterLocationToggle,
    this.initStyleUri = MapStyle.outdoorConst,
    this.initialMapPosition,
    this.onMapCreated,
    this.onTap,
    this.onLongTap,
    this.rotateGesturesEnabled = true,
    this.scrollGesturesEnabled = true,
    this.zoomGesturesEnabled = true,
    this.doubleClickZoomEnabled = true,
    this.pitchGestureEnabled = true,
    super.key,
  });

  final bool showFullscreenButton;
  final bool showMapStylesButton;
  final bool showSelectRouteButton;
  final bool showSetNorthButton;
  final bool showZoomButtons;
  final bool showCurrentLocationButton;
  final bool showCenterLocationButtonWhenEnabled;
  final bool showCenterLocationButtonAlways;
  final bool showAddLocationButton;
  final bool showOverlays;
  final int buttonTopOffset;

  /// Shown in the top left corner above the slope legend.
  final Widget? topLeftOverlay;

  final void Function(bool)? onFullscreenToggle;
  final void Function(bool)? onCenterLocationToggle;

  final String initStyleUri;

  /// defaults to [Settings.lastMapPosition]
  final LatLngZoom? initialMapPosition;

  final void Function(MapController)? onMapCreated;
  final void Function(LatLng)? onTap;
  final void Function(LatLng)? onLongTap;

  final bool rotateGesturesEnabled;
  final bool scrollGesturesEnabled;
  final bool zoomGesturesEnabled;
  final bool doubleClickZoomEnabled;
  final bool pitchGestureEnabled;

  @override
  State<MapboxMapWrapper> createState() => _MapboxMapWrapperState();
}

class _MapboxMapWrapperState extends State<MapboxMapWrapper> {
  late final AppLifecycleListener _lifecycleListener;

  LatLngZoom? _lastMapPosition;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      // dispose is not called when the app is killed while paused
      onPause: _saveMapPosition,
    );
  }

  @override
  void dispose() {
    _saveMapPosition();
    _lifecycleListener.dispose();
    super.dispose();
  }

  MapController? _mapController;
  late final MapReadyCallback _mapReadyCallback = MapReadyCallback(_onReady);

  // this can not be a BoolToggle because we a pointer to that the callback in CurrentLocationButton sees the update
  final Pointer<bool> _centerLocation = Pointer(true);
  Route? _selectedRoute;
  bool _slopeEnabled = false;

  final NullablePointer<List<CircleAnnotation>> _currentLocationMarker =
      NullablePointer.nullPointer();
  final NullablePointer<PolylineAnnotation> _line =
      NullablePointer.nullPointer();

  @override
  void didUpdateWidget(MapboxMapWrapper old) {
    super.didUpdateWidget(old);
    _setMapSettings();
  }

  void _saveMapPosition() {
    final lastMapPosition = _lastMapPosition;
    if (lastMapPosition != null) {
      unawaited(Settings.instance.setLastMapPosition(lastMapPosition));
    }
  }

  Future<void> _setMapSettings() async {
    await _mapController?.setGestureSettings(
      doubleTapZoomEnabled: widget.doubleClickZoomEnabled,
      zoomEnabled: widget.zoomGesturesEnabled,
      rotateEnabled: widget.rotateGesturesEnabled,
      scrollEnabled: widget.scrollGesturesEnabled,
      pitchEnabled: widget.pitchGestureEnabled,
    );
    await _mapController?.showScaleBar();
    await _mapController?.hideAttribution();
    await _mapController?.hideLogo();
    await _mapController?.hideCompass();
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    final mapController = await MapController.from(mapboxMap, context);
    if (mapController != null) {
      _mapController = mapController;
      mapController
        ..onTap((latLng) => widget.onTap?.call(latLng))
        ..onLongTap((latLng) => widget.onLongTap?.call(latLng));
      if (mounted) {
        setState(() {});
      }
      await _setMapSettings();
      _mapReadyCallback.onMapCreated(mapController);
    }
  }

  Future<void> _onReady(MapController mapController) async {
    if (mounted) {
      await mapController.setLatLngZoom(
        widget.initialMapPosition ?? context.read<Settings>().lastMapPosition,
      );
      widget.onMapCreated?.call(mapController);
    }
  }

  Future<void> _updateRoute(Route? route) async {
    // do not change bounds if the current position was added to the route,
    // but do change them when another route is selected
    final sameRoute = _selectedRoute != null && route?.id == _selectedRoute!.id;
    if (mounted) {
      setState(() => _selectedRoute = route);
    }
    await _mapController?.updateRouteLine(_line, _selectedRoute?.track);
    if (!sameRoute) {
      await _mapController?.setBoundsFromTracks(_selectedRoute?.track, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MapWidget(
          // Hybrid Composition++ fades a SurfaceView only if it is the
          // platform view itself, but mapbox nests it in its MapView
          textureView: true,
          styleUri: widget.initStyleUri,
          onMapCreated: _onMapCreated,
          onMapLoadedListener: _mapReadyCallback.onMapLoaded,
          onCameraChangeListener: (data) => _lastMapPosition = LatLngZoom(
            latLng: LatLng.fromPoint(data.cameraState.center),
            zoom: data.cameraState.zoom,
          ),
        ),
        if (widget.showOverlays)
          Positioned(
            top: widget.buttonTopOffset + 15,
            left: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.topLeftOverlay != null) ...[
                  widget.topLeftOverlay!,
                  Defaults.sizedBox.vertical.normal,
                ],
                if (_slopeEnabled) const SlopeLegend(),
              ],
            ),
          ),
        if (_mapController != null && widget.showOverlays)
          Positioned(
            top: widget.buttonTopOffset + 15,
            right: 15,
            child: ProviderConsumer(
              // Consumer to detect enabled change
              create: (_) => LocationUtils(),
              builder: (context, locationUtils, _) => Column(
                children: [
                  if (widget.showFullscreenButton) ...[
                    ToggleFullscreenButton(onToggle: widget.onFullscreenToggle),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showMapStylesButton) ...[
                    MapStylesButton(
                      mapController: _mapController!,
                      onSlopeToggle: (slope) {
                        if (mounted) {
                          setState(() => _slopeEnabled = slope);
                        }
                      },
                    ),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showSelectRouteButton) ...[
                    SelectRouteButton(
                      selectedRoute: _selectedRoute,
                      updateRoute: _updateRoute,
                    ),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showSetNorthButton) ...[
                    SetNorthButton(mapController: _mapController!),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showZoomButtons) ...[
                    ZoomMapButton(
                      mapController: _mapController!,
                      zoomDirection: ZoomDirection.zoomIn,
                    ),
                    Defaults.sizedBox.vertical.normal,
                    ZoomMapButton(
                      mapController: _mapController!,
                      zoomDirection: ZoomDirection.zoomOut,
                    ),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showCurrentLocationButton) ...[
                    CurrentLocationButton(
                      mapController: _mapController!,
                      locationUtils: locationUtils,
                      centerLocation: _centerLocation,
                      currentLocationMarker: _currentLocationMarker,
                    ),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showCenterLocationButtonWhenEnabled &&
                          locationUtils.enabled ||
                      widget.showCenterLocationButtonAlways) ...[
                    ToggleCenterLocationButton(
                      centerLocation: _centerLocation.object,
                      onToggle: () async {
                        setState(
                          () =>
                              _centerLocation.object = !_centerLocation.object,
                        );
                        if (_centerLocation.object) {
                          final latLng = locationUtils.lastLatLng;
                          if (latLng != null) {
                            await _mapController?.animateCenter(latLng);
                          }
                        }
                        widget.onCenterLocationToggle?.call(
                          _centerLocation.object,
                        );
                      },
                    ),
                    Defaults.sizedBox.vertical.normal,
                  ],
                  if (widget.showAddLocationButton &&
                      _selectedRoute != null &&
                      locationUtils.enabled)
                    AddLocationButton(
                      route: _selectedRoute!,
                      updateRoute: _updateRoute,
                      locationUtils: locationUtils,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
