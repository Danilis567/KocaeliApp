import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

const umuttepe = LatLng(40.8187372, 29.9229080);
const kobisDataUrl =
    'https://danilis567.github.io/ruti-api/downloads/kobis_park_yerleri/bisiklet-park-yerleri.json';
const kobisIndexUrl = 'https://danilis567.github.io/ruti-api/api_index.json';

class KobisStation {
  final String id, name, area;
  final int? bikes, docks;
  final int walk;
  final LatLng location;
  const KobisStation(
    this.name,
    this.area,
    this.bikes,
    this.docks,
    this.walk,
    this.location, {
    this.id = '',
  });
}

const kobisStations = [
  KobisStation(
    'SEKA Park',
    'Demo istasyon',
    6,
    8,
    4,
    LatLng(40.765, 29.912),
    id: 'demo-1',
  ),
  KobisStation(
    'İzmit Marina',
    'Demo istasyon',
    4,
    5,
    8,
    LatLng(40.760, 29.927),
    id: 'demo-2',
  ),
  KobisStation(
    'Yahya Kaptan',
    'Demo istasyon',
    0,
    12,
    12,
    LatLng(40.775, 29.975),
    id: 'demo-3',
  ),
];

List<KobisStation> parseKobisGeoJson(String raw) {
  final json = jsonDecode(raw);
  if (json is! Map ||
      json['type'] != 'FeatureCollection' ||
      json['features'] is! List) {
    throw const FormatException('KOBİS veri biçimi tanınmadı.');
  }
  final result = <KobisStation>[];
  final ids = <String>{};
  for (final row in json['features']) {
    if (row is! Map || row['geometry'] is! Map || row['properties'] is! Map)
      continue;
    final geometry = row['geometry'] as Map, p = row['properties'] as Map;
    final coords = geometry['coordinates'];
    if (geometry['type'] != 'Point' ||
        coords is! List ||
        coords.length < 2 ||
        coords[0] is! num ||
        coords[1] is! num)
      continue;
    final lon = (coords[0] as num).toDouble(),
        lat = (coords[1] as num).toDouble();
    if (!lon.isFinite || !lat.isFinite || lon.abs() > 180 || lat.abs() > 90)
      continue;
    final name = '${p['adi'] ?? ''}'.trim();
    if (name.isEmpty) continue;
    final id = '${p['objectid'] ?? row['id'] ?? '$lat,$lon'}';
    if (!ids.add(id)) continue;
    final address = '${p['adres'] ?? ''}'.trim();
    result.add(
      KobisStation(
        name.replaceFirst(RegExp(r'^Kobis\s+', caseSensitive: false), ''),
        address.isEmpty ? 'Adres bilgisi paylaşılmamış' : address,
        null,
        null,
        0,
        LatLng(lat, lon),
        id: id,
      ),
    );
  }
  if (result.isEmpty)
    throw const FormatException('Geçerli KOBİS istasyonu bulunamadı.');
  return result;
}

class KobisFeed extends ChangeNotifier {
  final bool demo;
  KobisFeed({this.demo = false}) {
    if (demo) {
      stations = List.of(kobisStations);
      origin = stations.first.location;
    }
  }
  List<KobisStation> stations = [];
  LatLng origin = umuttepe;
  bool loading = false, locating = false, livePosition = false, remote = false;
  DateTime? updated = DateTime.utc(2026, 6, 26, 19, 12);
  String? error, locationError;
  bool get liveMap => !demo;
  bool _loaded = false;
  double distanceTo(KobisStation station) =>
      const Distance().as(LengthUnit.Meter, origin, station.location);
  List<KobisStation> get nearby =>
      List.of(stations)..sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
  String distanceLabel(KobisStation station) {
    final meters = distanceTo(station);
    return meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  Future<void> load({bool refresh = false}) async {
    if (demo || loading || (_loaded && !refresh)) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (stations.isEmpty) {
        try {
          stations = parseKobisGeoJson(
            await rootBundle.loadString('assets/kobis-stations.json'),
          );
          notifyListeners();
        } catch (_) {}
      }
      final response = await http
          .get(Uri.parse(kobisDataUrl))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200)
        throw Exception('HTTP ${response.statusCode}');
      stations = parseKobisGeoJson(utf8.decode(response.bodyBytes));
      remote = true;
      try {
        final index = await http
            .get(Uri.parse(kobisIndexUrl))
            .timeout(const Duration(seconds: 6));
        if (index.statusCode == 200) {
          final values = jsonDecode(utf8.decode(index.bodyBytes));
          if (values is List)
            for (final row in values) {
              if (row is Map && row['name'] == 'kobis_park_yerleri')
                updated = DateTime.tryParse('${row['lastUpdated']}');
            }
        }
      } catch (_) {}
    } catch (_) {
      remote = false;
      error = stations.isEmpty
          ? 'İstasyon verisi alınamadı. Yeniden deneyebilirsin.'
          : 'Bağlantı kurulamadı; kayıtlı istasyon verisi gösteriliyor.';
    } finally {
      _loaded = true;
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> locate() async {
    if (locating || demo) return false;
    locating = true;
    locationError = null;
    notifyListeners();
    try {
      if (!await Geolocator.isLocationServiceEnabled().timeout(
        const Duration(seconds: 6),
      ))
        throw Exception('Konum servisi kapalı. Umuttepe gösteriliyor.');
      var permission = await Geolocator.checkPermission().timeout(
        const Duration(seconds: 6),
      );
      // On web getCurrentPosition both prompts and locates, with a timeout.
      // requestPermission would start a second, unbounded location request.
      if (permission == LocationPermission.denied && !kIsWeb)
        permission = await Geolocator.requestPermission().timeout(
          const Duration(seconds: 20),
        );
      if ((permission == LocationPermission.denied && !kIsWeb) ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Konum izni verilmedi. Umuttepe başlangıcını kullanabilirsin.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      ).timeout(const Duration(seconds: 20));
      origin = LatLng(position.latitude, position.longitude);
      livePosition = true;
      return true;
    } catch (e) {
      locationError = e.toString().startsWith('Exception: ')
          ? e.toString().substring(11)
          : 'Konum alınamadı. İzni ve cihaz konumunu kontrol et; haritadaki başlangıç korunuyor.';
      return false;
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  void useUmuttepe() {
    origin = umuttepe;
    livePosition = false;
    locationError = null;
    notifyListeners();
  }
}
