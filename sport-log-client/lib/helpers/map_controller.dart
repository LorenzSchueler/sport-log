import 'dart:convert';
import 'dart:math';

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Position;
import 'package:material_ui/material_ui.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/helpers/lat_lng.dart';
import 'package:sport_log/helpers/mounted_wrapper.dart';
import 'package:sport_log/helpers/pointer.dart';
import 'package:sport_log/models/cardio/position.dart';
import 'package:synchronized/synchronized.dart';

class MapController {
  MapController._(
    this.__controller,
    this.__lineManager,
    this.__circleManager,
    this.__pointManager,
  );

  static Future<MapController?> from(
    MapboxMap mapboxMap,
    BuildContext context,
  ) async {
    if (!context.mounted) {
      return null;
    }
    final lineManager = await mapboxMap.annotations
        .createPolylineAnnotationManager();
    if (!context.mounted) {
      return null;
    }
    final circleManager = await mapboxMap.annotations
        .createCircleAnnotationManager();
    if (!context.mounted) {
      return null;
    }
    final pointManager = await mapboxMap.annotations
        .createPointAnnotationManager();
    if (!context.mounted) {
      return null;
    }
    // tilting only in 3D; enableTerrain lifts the limit
    await mapboxMap.setBounds(CameraBoundsOptions(maxPitch: 0));
    if (!context.mounted) {
      return null;
    }
    return MapController._(
      MountedWrapper(mapboxMap, context),
      MountedWrapper(lineManager, context),
      MountedWrapper(circleManager, context),
      MountedWrapper(pointManager, context),
    );
  }

  final MountedWrapper<MapboxMap> __controller;
  MapboxMap? get _controller => __controller.ifMounted;
  final MountedWrapper<PolylineAnnotationManager> __lineManager;
  PolylineAnnotationManager? get _lineManager => __lineManager.ifMounted;
  final MountedWrapper<CircleAnnotationManager> __circleManager;
  CircleAnnotationManager? get _circleManager => __circleManager.ifMounted;
  final MountedWrapper<PointAnnotationManager> __pointManager;
  PointAnnotationManager? get _pointManager => __pointManager.ifMounted;
  final _lock = Lock();

  static const double _markerRadius = 8;
  static const double _gpsMarkerRadius = 20;
  static const double _noGpsMarkerRadius = 50;

  /// The default maximum pitch of Mapbox.
  static const double _maxPitch = 85;

  /// Austria, where basemap.at has its aerial imagery and Mapterhorn has high
  /// resolution elevation data.
  static const _austria = LatLngBounds(
    north: 49.1,
    south: 46.3,
    east: 17.2,
    west: 9.5,
  );

  Future<LatLng?> get center async {
    final point = (await _controller?.getCameraState())?.center;
    if (point == null) {
      return null;
    }
    return LatLng.fromPoint(point);
  }

  Future<double?> get zoom async => (await _controller?.getCameraState())?.zoom;

  Future<LatLngZoom?> get latLngZoom async {
    final state = await _controller?.getCameraState();
    if (state == null) {
      return null;
    }
    return LatLngZoom(latLng: LatLng.fromPoint(state.center), zoom: state.zoom);
  }

  Future<double?> get pitch async =>
      (await _controller?.getCameraState())?.pitch;

  Future<void> _animatePitchBy(double pitch) async =>
      _controller?.pitchBy(pitch, null);

  Future<void> animateCenter(LatLng center) async =>
      await _controller?.flyTo(center.toCameraOptionsCenter(), null);

  Future<void> setCenter(LatLng center) async =>
      await _controller?.setCamera(center.toCameraOptionsCenter());

  Future<void> setZoom(double zoom) async =>
      await _controller?.setCamera(CameraOptions(zoom: zoom));

  Future<void> animateZoom(double zoom) async =>
      await _controller?.flyTo(CameraOptions(zoom: zoom), null);

  Future<void> setLatLngZoom(LatLngZoom position) async =>
      await _controller?.setCamera(position.toCameraOptions());

  Future<void> animateLatLngZoom(LatLngZoom position) async =>
      await _controller?.flyTo(position.toCameraOptions(), null);

  Future<void> animateNorth() async =>
      await _controller?.flyTo(CameraOptions(bearing: 0), null);

  Future<CameraOptions?> _cameraForBounds(LatLngBounds bounds) async =>
      await _controller?.cameraForCoordinatesPadding(
        [
          LatLng(lat: bounds.north, lng: bounds.east).toPoint(),
          LatLng(lat: bounds.south, lng: bounds.west).toPoint(),
        ],
        CameraOptions(),
        MbxEdgeInsets(top: 10, left: 10, bottom: 10, right: 10), // pixel
        null,
        null,
      );

  Future<void> setBounds(LatLngBounds bounds) async {
    final camera = await _cameraForBounds(bounds);
    if (camera != null) {
      await _controller?.setCamera(camera);
    }
  }

  Future<void> animateBounds(LatLngBounds bounds) async {
    final camera = await _cameraForBounds(bounds);
    if (camera != null) {
      await _controller?.flyTo(camera, null);
    }
  }

  Future<void> setBoundsFromTracks(
    Iterable<Position>? track1,
    Iterable<Position>? track2,
  ) async {
    final bounds = LatLngBounds.combinedBounds(
      track1?.map((p) => p.latLng).latLngBounds,
      track2?.map((p) => p.latLng).latLngBounds,
    );
    if (bounds != null) {
      await setBounds(bounds);
    }
  }

  static int _floatToInt8(double x) {
    return (x * 255.0).round() & 0xff;
  }

  // alpha channel seems to be ignored
  int _colorToInt(Color color) =>
      (_floatToInt8(color.a) << 24) +
      (_floatToInt8(color.r) << 16) +
      (_floatToInt8(color.g) << 8) +
      _floatToInt8(color.b);

  Future<PolylineAnnotation?> addBoundingBoxLine(LatLngBounds bounds) async =>
      await _lineManager?.create(
        PolylineAnnotationOptions(
          geometry: bounds.toLineString(),
          lineWidth: 2,
          lineColor: _colorToInt(Defaults.mapbox.trackLineColor),
        ),
      );

  Future<void> updateBoundingBoxLine(
    NullablePointer<PolylineAnnotation> line,
    LatLngBounds? bounds,
  ) async {
    await _lock.synchronized(() async {
      if (line.isNull && bounds != null) {
        line.object = await addBoundingBoxLine(bounds);
      } else if (line.isNotNull && bounds != null) {
        line.object!.geometry = bounds.toLineString();
        await _lineManager?.update(line.object!);
      } else if (line.isNotNull && bounds == null) {
        await _lineManager?.delete(line.object!);
        line.setNull();
      }
    });
  }

  Future<PolylineAnnotation?> addLine(
    Iterable<Position> route,
    Color color, {
    double? lineOpacity,
  }) async => await _lineManager?.create(
    PolylineAnnotationOptions(
      geometry: route.map((p) => p.latLng).toLineString(),
      lineWidth: 2,
      lineColor: _colorToInt(color),
      lineOpacity: lineOpacity,
    ),
  );

  Future<void> updateLine(
    NullablePointer<PolylineAnnotation> line,
    Iterable<Position>? track,
    Color color, {
    double? lineOpacity,
  }) async {
    await _lock.synchronized(() async {
      if (line.isNull && track != null) {
        line.object = await addLine(track, color, lineOpacity: lineOpacity);
      } else if (line.isNotNull && track != null) {
        line.object!
          ..geometry = track.map((p) => p.latLng).toLineString()
          ..lineColor = _colorToInt(color)
          // update ignores null values, so set the default opacity explicitly
          ..lineOpacity = lineOpacity ?? 1;
        await _lineManager?.update(line.object!);
      } else if (line.isNotNull && track == null) {
        await removeLine(line.object!);
        line.setNull();
      }
    });
  }

  Future<void> removeLine(PolylineAnnotation line) async =>
      await _lineManager?.delete(line);

  Future<PolylineAnnotation?> addRouteLine(Iterable<Position> route) =>
      addLine(route, Defaults.mapbox.routeLineColor);

  Future<void> updateRouteLine(
    NullablePointer<PolylineAnnotation> line,
    Iterable<Position>? track,
  ) => updateLine(line, track, Defaults.mapbox.routeLineColor);

  Future<PolylineAnnotation?> addTrackLine(Iterable<Position> track) =>
      addLine(track, Defaults.mapbox.trackLineColor);

  Future<void> updateTrackLine(
    NullablePointer<PolylineAnnotation> line,
    Iterable<Position>? track, {
    double? lineOpacity,
  }) => updateLine(
    line,
    track,
    Defaults.mapbox.trackLineColor,
    lineOpacity: lineOpacity,
  );

  Future<List<CircleAnnotation>?> addCurrentLocationMarker(
    LatLng latLng,
    bool isGps,
  ) async {
    final color = _colorToInt(const Color.fromARGB(0xFF, 0, 0x60, 0xA0));
    return (await _circleManager?.createMulti([
      CircleAnnotationOptions(
        geometry: latLng.toPoint(),
        circleRadius: _markerRadius,
        circleColor: color,
        circleOpacity: 0.8,
      ),
      CircleAnnotationOptions(
        geometry: latLng.toPoint(),
        circleRadius: isGps ? _gpsMarkerRadius : _noGpsMarkerRadius,
        circleColor: color,
        circleOpacity: 0.4,
      ),
    ]))?.cast();
  }

  Future<void> updateCurrentLocationMarker(
    NullablePointer<List<CircleAnnotation>> circles,
    LatLng? latLng,
    bool isGps,
  ) async {
    await _lock.synchronized(() async {
      if (circles.isNull && latLng != null) {
        circles.object = await addCurrentLocationMarker(latLng, isGps);
      } else if (circles.isNotNull && latLng != null) {
        circles.object = circles.object!
            .map((c) => c..geometry = latLng.toPoint())
            .toList();
        circles.object![1].circleRadius = isGps
            ? _gpsMarkerRadius
            : _noGpsMarkerRadius;
        for (final circle in circles.object!) {
          await _circleManager?.update(circle);
        }
      } else if (circles.isNotNull && latLng == null) {
        for (final circle in circles.object!) {
          await _circleManager?.delete(circle);
        }
        circles.setNull();
      }
    });
  }

  Future<CircleAnnotation?> addMarker(LatLng latLng, Color color) async =>
      await _circleManager?.create(
        CircleAnnotationOptions(
          geometry: latLng.toPoint(),
          circleRadius: _markerRadius,
          circleColor: _colorToInt(color),
          circleOpacity: 0.5,
        ),
      );

  Future<void> updateMarker(
    NullablePointer<CircleAnnotation> circle,
    LatLng? latLng,
    Color color,
  ) async {
    await _lock.synchronized(() async {
      if (circle.isNull && latLng != null) {
        circle.object = await addMarker(latLng, color);
      } else if (circle.isNotNull && latLng != null) {
        circle.object!.geometry = latLng.toPoint();
        await _circleManager?.update(circle.object!);
      } else if (circle.isNotNull && latLng == null) {
        await _circleManager?.delete(circle.object!);
        circle.setNull();
      }
    });
  }

  Future<void> removeAllMarkers() async => await _circleManager?.deleteAll();

  Future<CircleAnnotation?> addTrackMarker(LatLng latLng) =>
      addMarker(latLng, Defaults.mapbox.trackLineColor);

  Future<CircleAnnotation?> addRouteMarker(LatLng latLng) =>
      addMarker(latLng, Defaults.mapbox.routeLineColor);

  Future<void> updateTrackMarker(
    NullablePointer<CircleAnnotation> circle,
    LatLng? latLng,
  ) => updateMarker(circle, latLng, Defaults.mapbox.trackLineColor);

  Future<void> updateRouteMarker(
    NullablePointer<CircleAnnotation> circle,
    LatLng? latLng,
  ) => updateMarker(circle, latLng, Defaults.mapbox.routeLineColor);

  Future<PointAnnotation?> addLabel(LatLng latLng, String label) async =>
      await _pointManager?.create(
        PointAnnotationOptions(
          geometry: latLng.toPoint(),
          textField: label,
          textOffset: [0, 1],
        ),
      );

  Future<void> removeAllLabels() async => await _pointManager?.deleteAll();

  Future<void> setStyle(String styleUri) async =>
      await _controller?.setStyleURI(styleUri);

  Future<String?> getStyle() async => await _controller?.getStyleURI();

  /// Adds the aerial imagery of basemap.at directly above the Mapbox satellite
  /// imagery, which remains visible where no tiles of basemap.at load.
  ///
  /// basemap.at fills the area outside of Austria with white, so
  /// `AustrianAerialImageryFilter` on Android answers the requests for tiles
  /// that the aerial imagery does not cover with 404.
  Future<void> addAustrianAerialImagery() async {
    const sourceId = "austrian-aerial-imagery-source";
    await _addSource(
      RasterSource(
        id: sourceId,
        tiles: [
          "https://mapsneu.wien.gv.at/basemap/bmaporthofoto30cm/normal/google3857/{z}/{y}/{x}.jpeg",
        ],
        // the tiles have 256 px; 128 loads them one zoom level deeper to match
        // the 512 px tiles of the Mapbox imagery on high density screens
        tileSize: 128,
        bounds: [_austria.west, _austria.south, _austria.east, _austria.north],
        maxzoom: 19,
      ),
    );
    await _addLayer(
      RasterLayer(id: "austrian-aerial-imagery-layer", sourceId: sourceId),
      // the Mapbox imagery of MapStyle.satelliteStreetsWithPaths
      LayerPosition(above: "satellite"),
    );
  }

  /// Adds the source of the elevation data at [latLng] unless it exists and
  /// returns its id, which is [sourceId] followed by the name of the data.
  ///
  /// Uses Mapterhorn within [_austria], where it has data with a resolution of
  /// up to 1 m, and Mapbox elsewhere, where Mapterhorn often has only 30 m.
  Future<String> _addTerrainSource(String sourceId, LatLng latLng) async {
    final mapterhorn = _austria.contains(latLng);
    final id = "$sourceId-${mapterhorn ? "mapterhorn" : "mapbox"}";
    if (!(await _sourceExists(id) ?? true)) {
      await _addSource(
        mapterhorn
            ? RasterDemSource(
                id: id,
                tiles: ["https://tiles.mapterhorn.com/{z}/{x}/{y}.webp"],
                encoding: Encoding.TERRARIUM,
                tileSize: 512,
                // tiles beyond the resolution of the data are missing and
                // replaced by their parent tile
                maxzoom: 18,
              )
            : RasterDemSource(
                id: id,
                url: 'mapbox://mapbox.mapbox-terrain-dem-v1',
              ),
      );
    }
    return id;
  }

  /// Uses the elevation data at [latLng] for the terrain.
  Future<void> _setTerrainSource(String sourceId, LatLng latLng) async {
    final id = await _addTerrainSource(sourceId, latLng);
    final source = await _controller?.getStyleTerrainProperty("source");
    if (source?.value != id) {
      await _controller?.setStyleTerrain(jsonEncode({"source": id}));
    }
  }

  Future<void> enableHillshade(String sourceId, String layerId) async {
    final center = await this.center;
    if (center == null) {
      return;
    }
    await _addLayer(
      HillshadeLayer(
        id: layerId,
        sourceId: await _addTerrainSource(sourceId, center),
        hillshadeShadowColor: 0x404040,
        hillshadeHighlightColor: 0x404040,
      ),
    );
  }

  /// Adds the slope within [_austria] in the classes of `SlopeLegend`, which
  /// `SlopeTiles` on Android computes from the elevation data of Mapterhorn.
  Future<void> enableSlope(String sourceId, String layerId) async {
    if (!(await _sourceExists(sourceId) ?? true)) {
      await _addSource(
        RasterSource(
          id: sourceId,
          // the fragment marks the requests for SlopeTiles and is not sent
          tiles: ["https://tiles.mapterhorn.com/{z}/{x}/{y}.webp#slope"],
          tileSize: 512,
          bounds: [
            _austria.west,
            _austria.south,
            _austria.east,
            _austria.north,
          ],
          // as in _addTerrainSource
          maxzoom: 18,
        ),
      );
    }
    await _addLayer(
      RasterLayer(
        id: layerId,
        sourceId: sourceId,
        rasterOpacity: 0.4,
        minZoom: 10,
      ),
    );
  }

  Future<void> disableLayer(String layerId) => _removeLayer(layerId);

  Future<bool> layerEnabled(String layerId) => _layerExists(layerId);

  Future<void> enableTerrain(String sourceId, double initPitch) async {
    final center = await this.center;
    if (center == null) {
      return;
    }
    await _setTerrainSource(sourceId, center);
    await _controller?.setBounds(CameraBoundsOptions(maxPitch: _maxPitch));
    final currentPitch = await pitch;
    if (currentPitch != null) {
      await _animatePitchBy(initPitch - currentPitch);
    }
  }

  Future<void> disableTerrain() async {
    await _controller?.removeStyleTerrain();
    await _controller?.setBounds(CameraBoundsOptions(maxPitch: 0));
  }

  Future<bool> terrainEnabled() async {
    final source = await _controller?.getStyleTerrainProperty("source");
    return ![null, ""].contains(source?.value);
  }

  Future<bool?> _sourceExists(String sourceId) async =>
      await _controller?.styleSourceExists(sourceId);

  Future<void> _addSource(Source source) async =>
      await _controller?.addSource(source);

  Future<bool> _layerExists(String layerId) async =>
      await _controller?.styleLayerExists(layerId) ?? false;

  Future<void> _addLayer(Layer layer, [LayerPosition? position]) async =>
      await _controller?.addLayer(layer, position);

  Future<void> _removeLayer(String layerId) async =>
      await _controller?.removeStyleLayer(layerId);

  Future<void> hideAttribution() async => await _controller?.attribution
      .updateSettings(AttributionSettings(enabled: false));

  Future<void> hideLogo() async =>
      await _controller?.logo.updateSettings(LogoSettings(enabled: false));

  Future<void> hideCompass() async => await _controller?.compass.updateSettings(
    CompassSettings(enabled: false),
  );

  Future<void> showScaleBar() async =>
      await _controller?.scaleBar.updateSettings(
        ScaleBarSettings(
          enabled: true,
          position: OrnamentPosition.BOTTOM_RIGHT,
        ),
      );

  Future<void> setGestureSettings({
    required bool doubleTapZoomEnabled,
    required bool zoomEnabled,
    required bool rotateEnabled,
    required bool scrollEnabled,
    required bool pitchEnabled,
  }) async => await _controller?.gestures.updateSettings(
    GesturesSettings(
      doubleTapToZoomInEnabled: doubleTapZoomEnabled,
      doubleTouchToZoomOutEnabled: false,
      rotateEnabled: rotateEnabled,
      scrollEnabled: scrollEnabled,
      pitchEnabled: pitchEnabled,
      pinchToZoomEnabled: zoomEnabled,
      quickZoomEnabled: false,
      pinchPanEnabled: false,
      simultaneousRotateAndPinchToZoomEnabled: rotateEnabled && zoomEnabled,
    ),
  );

  Future<void> disableAllGestures() => setGestureSettings(
    doubleTapZoomEnabled: false,
    rotateEnabled: false,
    scrollEnabled: false,
    pitchEnabled: false,
    zoomEnabled: false,
  );

  void onTap(void Function(LatLng) callback) => _controller?.addInteraction(
    TapInteraction.onMap(
      (gestureContext) => callback(LatLng.fromPoint(gestureContext.point)),
    ),
  );

  void onLongTap(void Function(LatLng) callback) => _controller?.addInteraction(
    LongTapInteraction.onMap(
      (gestureContext) => callback(LatLng.fromPoint(gestureContext.point)),
    ),
  );
}

class ElevationMapController {
  const ElevationMapController(this._mapController);

  static const terrainSourceId = "elevation-terrain-source";

  final MapController _mapController;
  MapboxMap? get _controller => _mapController._controller;

  Future<double?> getElevation(LatLng latLng) async {
    // setZoom = 15 & enableTerrain called in ElevationMap.onMapCreated
    if (_controller == null) {
      return null;
    }
    await _mapController.setCenter(latLng);
    await _mapController._setTerrainSource(terrainSourceId, latLng);
    double? elevation;
    for (var attempt = 0; attempt < 8; attempt++) {
      elevation = await _controller?.getElevation(latLng.toPoint());
      if (elevation != null) {
        break;
      }
      // ignore: inference_failure_on_instance_creation
      await Future.delayed(Duration(milliseconds: 10 * pow(2, attempt) as int));
    }
    return elevation;
  }
}
