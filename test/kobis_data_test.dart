import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rillo/kobis_data.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

class LocationStub extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: 40.8239,
    longitude: 29.9218,
    timestamp: DateTime(2026),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  test(
    'Device location updates origin and Umuttepe reset restores fallback',
    () async {
      final previous = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = LocationStub();
      addTearDown(() => GeolocatorPlatform.instance = previous);
      final feed = KobisFeed();
      expect(await feed.locate(), isTrue);
      expect(feed.livePosition, isTrue);
      expect(feed.origin.latitude, 40.8239);
      expect(feed.locating, isFalse);
      feed.useUmuttepe();
      expect(feed.origin, umuttepe);
      expect(feed.livePosition, isFalse);
    },
  );
  test(
    'Denied location keeps Umuttepe and provides recovery message',
    () async {
      final previous = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = LocationStub()
        ..permission = LocationPermission.deniedForever;
      addTearDown(() => GeolocatorPlatform.instance = previous);
      final feed = KobisFeed();
      expect(await feed.locate(), isFalse);
      expect(feed.origin, umuttepe);
      expect(feed.locationError, contains('Konum izni verilmedi'));
      expect(feed.locating, isFalse);
    },
  );
  test('Real GeoJSON preserves coordinates and never invents availability', () {
    final stations = parseKobisGeoJson(
      File('assets/kobis-stations.json').readAsStringSync(),
    );
    expect(stations.length, 77);
    final gate = stations.firstWhere((s) => s.name == 'KOÜ A Kapı');
    expect(gate.location.latitude, closeTo(40.823954494, .000001));
    expect(gate.location.longitude, closeTo(29.921860736, .000001));
    expect(stations.every((s) => s.bikes == null && s.docks == null), isTrue);
    final feed = KobisFeed()..stations = stations;
    expect(feed.nearby.first.name, 'KOÜ Sosyal Tesis');
    final sorted = feed.nearby.map(feed.distanceTo).toList();
    expect(sorted, orderedEquals([...sorted]..sort()));
  });
  test('Malformed and duplicate geometry is excluded', () {
    Map<String, dynamic> point(Object coordinates, int id) => {
      'type': 'Feature',
      'geometry': {'type': 'Point', 'coordinates': coordinates},
      'properties': {'adi': 'Kobis Test', 'objectid': id, 'adres': ' '},
    };
    final stations = parseKobisGeoJson(
      jsonEncode({
        'type': 'FeatureCollection',
        'features': [
          point([29.9, 40.8], 1),
          point([29.9, 40.8], 1),
          point([200, 40], 2),
          point(['x', 40], 3),
        ],
      }),
    );
    expect(stations.length, 1);
    expect(stations.single.area, 'Adres bilgisi paylaşılmamış');
    expect(() => parseKobisGeoJson('{}'), throwsFormatException);
  });
}
