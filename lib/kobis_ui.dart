part of 'transport_ui.dart';

void openKobis(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class KobisHome extends StatefulWidget {
  final RilloState state;
  const KobisHome(this.state, {super.key});
  @override
  State<KobisHome> createState() => _KobisHomeState();
}

class _KobisHomeState extends State<KobisHome> {
  String? selectedId;
  KobisFeed get feed => s.kobis;
  @override
  void initState() {
    super.initState();
    feed.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) feed.load();
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    feed.removeListener(_changed);
    super.dispose();
  }

  RilloState get s => widget.state;
  @override
  Widget build(BuildContext context) {
    final nearby = feed.nearby;
    final station = nearby.isEmpty
        ? null
        : nearby.firstWhere(
            (p) => p.id == selectedId,
            orElse: () => nearby.first,
          );
    return ListView(
      key: const PageStorageKey('kobis-home'),
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 24),
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: rLime,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.pedal_bike_rounded, size: 23),
            ),
            const SizedBox(width: 9),
            const Text(
              'KOBİS',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Bisiklet geçmişim',
              onPressed: () => openKobis(context, KobisHistoryPage(s)),
              icon: const Icon(Icons.history_rounded, size: 23),
            ),
            IconButton(
              tooltip: 'KOBİS nasıl çalışır?',
              onPressed: () => openKobis(context, const KobisHelpPage()),
              icon: const Icon(Icons.info_outline_rounded, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Biraz hava al.',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Şehri iki tekerde keşfet.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF75806B)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: rGrey,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DİJİTAL KART',
                    style: TextStyle(
                      fontSize: 8,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.preferences['hideBalance']!
                        ? '•••• ₺'
                        : tl(s.balanceOf(2)),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (s.bikeRide != null) ...[
          Material(
            color: rGreen,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => openKobis(context, KobisActiveRidePage(s)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.pedal_bike_rounded, color: rLime),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sürüşün devam ediyor',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${s.bikeRide!.bike} · Demo sürüş',
                            style: const TextStyle(color: rBeige, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: rLime,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _KobisMap(
          s,
          station,
          onSelected: (p) => setState(() => selectedId = p.id),
        ),
        const SizedBox(height: 10),
        Text(
          feed.error ??
              '${feed.remote ? "Ruti API" : "Kayıtlı veri"} · ${feed.stations.length} istasyon · Kuş uçuşu mesafe',
          style: const TextStyle(fontSize: 10, color: Color(0xFF75806B)),
        ),
        if (feed.locationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              feed.locationError!,
              style: const TextStyle(fontSize: 11),
            ),
          ),
        if (feed.loading) const LinearProgressIndicator(minHeight: 2),
        if (station == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: TextButton(
              onPressed: () => feed.load(refresh: true),
              child: const Text('İstasyonları yeniden yükle'),
            ),
          ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Yakınındaki istasyon',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
            ),
            TextButton(
              onPressed: () => openKobis(context, KobisStationsPage(s)),
              child: const Text('Tümü', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        if (station != null) ...[
          Material(
            color: rGrey,
            borderRadius: BorderRadius.circular(21),
            child: InkWell(
              borderRadius: BorderRadius.circular(21),
              onTap: () => openKobis(context, KobisStationPage(s, station)),
              child: Padding(
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            station.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5,
                            ),
                          ),
                        ),
                        const Icon(Icons.north_east_rounded, size: 19),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${station.area} · ${feed.distanceLabel(station)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF75806B),
                      ),
                    ),
                    const SizedBox(height: 17),
                    if (station.bikes == null)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Müsaitlik · Canlı veri yok',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF75806B),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: _Availability(
                            Icons.pedal_bike_rounded,
                            station.bikes?.toString() ?? '—',
                            'bisiklet',
                          ),
                        ),
                        Container(
                          height: 32,
                          width: 1,
                          color: const Color(0xFFDDE2D3),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _Availability(
                            Icons.local_parking_rounded,
                            station.docks?.toString() ?? '—',
                            'boş park',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: s.bikeRide != null
                ? () => openKobis(context, KobisActiveRidePage(s))
                : station.bikes == 0
                ? null
                : () => openKobis(context, KobisScanPage(s, station)),
            icon: Icon(
              s.bikeRide != null
                  ? Icons.pedal_bike_rounded
                  : Icons.qr_code_scanner_rounded,
              size: 20,
            ),
            label: Text(
              s.bikeRide != null
                  ? 'Sürüşüme dön'
                  : station.bikes == 0
                  ? 'Bu istasyonda bisiklet yok'
                  : 'Bisiklet tara',
            ),
          ),
        ],
        const SizedBox(height: 20),
        Material(
          color: rBeige,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => openKobis(context, BikeCampaignPage(s)),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.swap_calls_rounded, size: 23),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bir biniş, bir pedal.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Dijital Kartla aktarma avantajını keşfet.',
                          style: TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 19),
                ],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 14),
          child: Text(
            'İstasyonlar Ruti API’den, harita OpenStreetMap’ten alınır. Bisiklet ve boş park için canlı veri yok. Kiralama akışı demodur; gerçek kilit açılmaz.',
            style: TextStyle(
              fontSize: 10,
              height: 1.5,
              color: Color(0xFF859079),
            ),
          ),
        ),
      ],
    );
  }
}

class _KobisMap extends StatefulWidget {
  final RilloState s;
  final KobisStation? station;
  final ValueChanged<KobisStation> onSelected;
  final bool fullScreen;
  final LatLng? center;
  final double zoom;
  const _KobisMap(
    this.s,
    this.station, {
    required this.onSelected,
    this.fullScreen = false,
    this.center,
    this.zoom = 14.5,
  });
  @override
  State<_KobisMap> createState() => _KobisMapState();
}

class _KobisMapState extends State<_KobisMap> {
  final map = MapController();
  KobisStation? selected;
  KobisFeed get feed => widget.s.kobis;
  @override
  void didUpdateWidget(covariant _KobisMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.station?.id != widget.station?.id) selected = null;
  }

  @override
  void initState() {
    super.initState();
    feed.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    feed.removeListener(_changed);
    map.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    if (await feed.locate() && mounted) {
      setState(() => selected = null);
      if (feed.liveMap) map.move(feed.origin, 14.5);
      if (feed.nearby.isNotEmpty) widget.onSelected(feed.nearby.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final station = selected ?? widget.station;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.fullScreen ? 0 : 24),
      child: SizedBox(
        height: widget.fullScreen ? double.infinity : 300,
        child: Stack(
          children: [
            if (feed.liveMap)
              FlutterMap(
                mapController: map,
                options: MapOptions(
                  initialCenter: widget.center ?? feed.origin,
                  initialZoom: widget.zoom,
                  minZoom: 3,
                  maxZoom: 19,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.kocaeli.wallet',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: feed.origin,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF3578E5),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                        ),
                      ),
                      ...feed.stations.map(
                        (p) => Marker(
                          point: p.location,
                          width: 42,
                          height: 42,
                          child: _pin(p, station),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Material(
                        color: Colors.white.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(5),
                        child: InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 3,
                            ),
                            child: Text(
                              '© OpenStreetMap',
                              style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF65705C),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              Container(
                color: rGrey,
                alignment: Alignment.center,
                child: Wrap(
                  children: feed.stations.map((p) => _pin(p, station)).toList(),
                ),
              ),
            Positioned(
              left: 12,
              top: 12,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    feed.useUmuttepe();
                    setState(() => selected = null);
                    if (feed.liveMap) map.move(feed.origin, 14.5);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.place_outlined, size: 15),
                        const SizedBox(width: 5),
                        Text(
                          feed.livePosition ? 'Konumum' : 'Umuttepe',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              top: 8,
              child: Column(
                children: [
                  IconButton.filledTonal(
                    tooltip: widget.fullScreen
                        ? 'Haritayı küçült'
                        : 'Haritayı büyüt',
                    onPressed: () {
                      if (widget.fullScreen) {
                        Navigator.of(context).pop();
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('KOBİS haritası')),
                            body: SafeArea(
                              child: _KobisMap(
                                widget.s,
                                station,
                                fullScreen: true,
                                center: feed.liveMap
                                    ? map.camera.center
                                    : feed.origin,
                                zoom: feed.liveMap ? map.camera.zoom : 14.5,
                                onSelected: widget.onSelected,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      widget.fullScreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      size: 22,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Konumumu kullan',
                    onPressed: feed.locating ? null : _locate,
                    icon: feed.locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded, size: 20),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'İstasyonları yenile',
                    onPressed: feed.loading
                        ? null
                        : () => feed.load(refresh: true),
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pin(KobisStation p, KobisStation? selected) => Tooltip(
    message: p.name,
    child: Semantics(
      button: true,
      selected: p.id == selected?.id,
      label: p.name,
      child: InkWell(
        onTap: () {
          setState(() => this.selected = p);
          widget.onSelected(p);
        },
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: p.id == selected?.id ? rGreen : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: p.id == selected?.id ? rLime : rGreen,
              width: 2,
            ),
          ),
          child: Icon(
            Icons.pedal_bike_rounded,
            color: p.id == selected?.id ? rLime : rGreen,
            size: 21,
          ),
        ),
      ),
    ),
  );
}

class _Availability extends StatelessWidget {
  final IconData icon;
  final String count, label;
  const _Availability(this.icon, this.count, this.label);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 22),
      const SizedBox(width: 9),
      Text(
        count,
        style: const TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF737C6C)),
        ),
      ),
    ],
  );
}

class KobisStationsPage extends StatelessWidget {
  final RilloState s;
  const KobisStationsPage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => DetailPage('KOBİS istasyonları', [
    sectionLabel(
      'Sana yakın bir başlangıç.',
      '${s.kobis.stations.length} istasyon · Kuş uçuşu mesafe',
    ),
    ...s.kobis.nearby.map(
      (station) => InfoTile(
        icon: Icons.pedal_bike_rounded,
        title: station.name,
        subtitle: station.area,
        trailing: s.kobis.distanceLabel(station),
        onTap: () => openKobis(context, KobisStationPage(s, station)),
      ),
    ),
    const DemoNote(
      'Ruti API · kobis_park_yerleri. Bisiklet ve boş park sayıları kaynakta bulunmuyor; canlı veri yok.',
    ),
  ]);
}

class KobisStationPage extends StatelessWidget {
  final RilloState s;
  final KobisStation station;
  const KobisStationPage(this.s, this.station, {super.key});
  @override
  Widget build(BuildContext context) => DetailPage('İstasyon detayı', [
    sectionLabel(
      station.name,
      '${station.area} · ${s.kobis.distanceLabel(station)} kuş uçuşu',
    ),
    const SizedBox(
      height: 190,
      child: CustomPaint(painter: _KobisBicyclePainter()),
    ),
    const SizedBox(height: 20),
    _SummaryPanel(
      rows: [
        (
          'Kullanılabilir bisiklet',
          station.bikes?.toString() ?? 'Canlı veri yok',
        ),
        ('Boş iade parkı', station.docks?.toString() ?? 'Canlı veri yok'),
        ('Ödeme', 'Dijital Kart'),
      ],
    ),
    const SizedBox(height: 22),
    FilledButton.icon(
      onPressed: station.bikes == 0 || s.bikeRide != null
          ? null
          : () => openKobis(context, KobisScanPage(s, station)),
      icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
      label: const Text('Bu istasyondan kirala'),
    ),
    const SizedBox(height: 16),
    const Text(
      'Bisikleti teslim alırken',
      style: TextStyle(fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 8),
    const Text(
      'Frenleri, lastikleri ve sele yüksekliğini kontrol et. Sorunlu bisikleti kullanmadan farklı bir bisiklet seç.',
      style: TextStyle(fontSize: 12, height: 1.6),
    ),
    const DemoNote(
      'İstasyon konumu gerçektir. Bisiklet görseli ve kiralama akışı demodur. Gerçek kilit açılmaz.',
    ),
  ]);
}

class _KobisBicyclePainter extends CustomPainter {
  const _KobisBicyclePainter();
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.translate((size.width - size.height * 1.65) / 2, 0);
    c.scale(size.height / 180);
    final outline = Paint()
      ..color = rGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawOval(const Rect.fromLTWH(12, 151, 275, 15), Paint()..color = rGrey);
    for (final center in [const Offset(58, 116), const Offset(239, 116)]) {
      c.drawCircle(
        center,
        44,
        Paint()
          ..color = rGreen
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7,
      );
      c.drawCircle(
        center,
        36,
        Paint()
          ..color = rBeige
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (var i = 0; i < 8; i++) {
        c.save();
        c.translate(center.dx, center.dy);
        c.rotate(i * .785398);
        c.drawLine(
          Offset.zero,
          const Offset(0, 35),
          Paint()
            ..color = const Color(0xFFB7C2AC)
            ..strokeWidth = 1,
        );
        c.restore();
      }
      c.drawCircle(center, 4, Paint()..color = rGreen);
    }
    c.drawPath(
      Path()
        ..moveTo(58, 116)
        ..lineTo(117, 67)
        ..lineTo(146, 116)
        ..close(),
      outline,
    );
    c.drawPath(
      Path()
        ..moveTo(117, 67)
        ..lineTo(195, 66)
        ..lineTo(175, 112)
        ..quadraticBezierTo(167, 125, 146, 116),
      Paint()
        ..color = rLime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    c.drawPath(
      Path()
        ..moveTo(239, 116)
        ..lineTo(195, 55)
        ..lineTo(190, 36)
        ..lineTo(208, 29)
        ..lineTo(221, 33),
      outline,
    );
    c.drawLine(const Offset(117, 67), const Offset(108, 48), outline);
    c.drawLine(
      const Offset(94, 47),
      const Offset(121, 47),
      outline..strokeWidth = 8,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(190, 40, 34, 24),
        const Radius.circular(4),
      ),
      Paint()..color = rBeige,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(190, 40, 34, 24),
        const Radius.circular(4),
      ),
      outline..strokeWidth = 2,
    );
    c.drawCircle(const Offset(146, 116), 11, Paint()..color = rGreen);
    c.drawLine(
      const Offset(146, 116),
      const Offset(159, 127),
      outline..strokeWidth = 3,
    );
    c.drawLine(const Offset(154, 128), const Offset(166, 128), outline);
    c.restore();
  }

  @override
  bool shouldRepaint(_KobisBicyclePainter old) => false;
}

class KobisScanPage extends StatefulWidget {
  final RilloState s;
  final KobisStation station;
  const KobisScanPage(this.s, this.station, {super.key});
  @override
  State<KobisScanPage> createState() => _KobisScanPageState();
}

class _KobisScanPageState extends State<KobisScanPage> {
  final code = TextEditingController();
  String? error;
  bool manual = false, opening = false, cameraPaused = false;
  int cameraRevision = 0;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> proceed(String value, {bool scanned = false}) async {
    if (opening || !mounted) return;
    if (!scanned && !RegExp(r'^\d{8}$').hasMatch(value.trim())) {
      setState(() => error = '8 haneli bisiklet kodunu gir. Örnek: 12135656.');
      return;
    }
    if (scanned && value.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      opening = true;
      manual = false;
    });
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KobisRentalPage(
          widget.s,
          widget.station,
          scanned ? '12135656' : value.trim(),
        ),
      ),
    );
    if (mounted) setState(() => opening = false);
  }

  Future<void> help() async {
    setState(() => cameraPaused = true);
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const KobisHelpPage()));
    if (mounted) setState(() => cameraPaused = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF19231D),
    body: SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final stageHeight = (bounds.maxHeight * .63).clamp(390.0, 620.0);
          return SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  height: stageHeight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Geri',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.pedal_bike_rounded,
                              size: 19,
                              color: rLime,
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'KOBİS',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.5,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Tarama yardımı',
                              onPressed: help,
                              icon: const Icon(
                                Icons.help_outline_rounded,
                                color: Colors.white70,
                                size: 23,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(26, 22, 26, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bisiklet tara',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -.8,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'QR kodunu çerçeveye hizala.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFB4BEB5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: SizedBox.square(
                            dimension: (stageHeight * .48).clamp(190.0, 256.0),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(22),
                                    child: !manual && !opening && !cameraPaused
                                        ? KobisCameraView(
                                            key: ValueKey(cameraRevision),
                                            useDeviceCamera:
                                                !widget.s.kobis.demo,
                                            onRead: (raw) =>
                                                proceed(raw, scanned: true),
                                          )
                                        : const ColoredBox(
                                            color: Color(0xFF253128),
                                            child: Center(
                                              child: Icon(
                                                Icons.videocam_off_outlined,
                                                color: Colors.white54,
                                                size: 29,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                const Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _KobisViewfinderPainter(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .07),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 5, color: rLime),
                              SizedBox(width: 7),
                              Text(
                                'QR tarayıcı',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFCDD5CA),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: bounds.maxHeight - stageHeight > 0
                        ? bounds.maxHeight - stageHeight
                        : 0,
                  ),
                  padding: EdgeInsets.fromLTRB(
                    24,
                    24,
                    24,
                    20 + MediaQuery.paddingOf(context).bottom,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: rBeige,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.pedal_bike_rounded,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'BAŞLANGIÇ İSTASYONU',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: .8,
                                    color: Color(0xFF75806B),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  widget.station.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 21),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: rLime,
                            foregroundColor: rGreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: () => setState(() {
                            manual = false;
                            cameraRevision++;
                          }),
                          child: const Row(
                            children: [
                              Icon(Icons.qr_code_scanner_rounded, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Kamerayı aç',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              SizedBox(width: 10),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextButton.icon(
                        onPressed: () => setState(() => manual = !manual),
                        icon: const Icon(Icons.keyboard_alt_outlined, size: 20),
                        label: const Text(
                          'Kodu elle gir',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                      if (manual) ...[
                        const SizedBox(height: 8),
                        TextField(
                          key: const ValueKey('bike-code'),
                          controller: code,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          onSubmitted: proceed,
                          onChanged: (_) {
                            if (error != null) setState(() => error = null);
                          },
                          decoration: InputDecoration(
                            hintText: '12135656',
                            labelText: 'Bisiklet numarası',
                            errorText: error,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => proceed(code.text),
                          child: const Text('Bisikleti kontrol et'),
                        ),
                      ],
                      const SizedBox(height: 7),
                      const Text(
                        'Herhangi bir QR veya 12135656 koduyla dene. Gerçek kilit açılmaz.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.5,
                          color: Color(0xFF75806B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _KobisViewfinderPainter extends CustomPainter {
  const _KobisViewfinderPainter();
  @override
  void paint(Canvas c, Size s) {
    final rect = (Offset.zero & s).deflate(3);

    c.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(22)),
      Paint()
        ..color = Colors.white.withValues(alpha: .06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final pen = Paint()
      ..color = rLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final radius = 21.0;
    for (final x in [-1.0, 1.0]) {
      for (final y in [-1.0, 1.0]) {
        c.save();
        c.translate(
          x < 0 ? rect.left : rect.right,
          y < 0 ? rect.top : rect.bottom,
        );
        c.scale(-x, -y);
        c.drawPath(
          Path()
            ..moveTo(0, 38)
            ..lineTo(0, radius)
            ..quadraticBezierTo(0, 0, radius, 0)
            ..lineTo(38, 0),
          pen,
        );
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_KobisViewfinderPainter old) => false;
}

class KobisRentalPage extends StatefulWidget {
  final RilloState s;
  final KobisStation station;
  final String bike;
  const KobisRentalPage(this.s, this.station, this.bike, {super.key});
  @override
  State<KobisRentalPage> createState() => _KobisRentalPageState();
}

class _KobisRentalPageState extends State<KobisRentalPage> {
  bool accepted = false;
  String? error;
  @override
  Widget build(BuildContext context) => DetailPage('Kiralama özeti', [
    Row(
      children: [
        const Expanded(
          child: Text(
            'Şehir bisikleti',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: rBeige,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'KOBİS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
    Text(
      widget.bike,
      style: const TextStyle(fontSize: 12, color: Color(0xFF75806B)),
    ),
    const SizedBox(
      height: 205,
      child: CustomPaint(painter: _KobisBicyclePainter()),
    ),
    _SummaryPanel(
      rows: [
        ('Teslim alma', widget.station.name),
        ('Ödeme kartı', 'Dijital Kart'),
        ('Kart bakiyesi', tl(widget.s.balanceOf(2))),
        ('Bu demo sürüşün bedeli', '0,00 ₺'),
      ],
    ),
    const SizedBox(height: 16),
    TextButton.icon(
      onPressed: () => openKobis(context, BikeCampaignPage(widget.s)),
      icon: const Icon(Icons.swap_calls_rounded, size: 19),
      label: const Text('Bisiklet aktarma avantajını incele'),
    ),
    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: accepted,
      onChanged: (v) => setState(() => accepted = v!),
      title: const Text(
        'Demo sürüşünü başlatmak istiyorum.',
        style: TextStyle(fontSize: 13),
      ),
      subtitle: const Text(
        'Gerçek kilit açılmaz, bakiye düşmez ve kampanya hakkı harcanmaz.',
        style: TextStyle(fontSize: 11, height: 1.5),
      ),
    ),
    if (error != null) errorText(error!),
    const SizedBox(height: 14),
    FilledButton.icon(
      onPressed: !accepted
          ? null
          : () {
              final message = widget.s.startBikeDemo(
                widget.bike,
                widget.station.name,
              );
              if (message != null) {
                setState(() => error = message);
                return;
              }
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => KobisActiveRidePage(widget.s),
                ),
              );
            },
      icon: const Icon(Icons.lock_open_rounded, size: 19),
      label: const Text('Demo sürüşünü başlat'),
    ),
    const DemoNote(
      'Gerçek kullanımda tarife ve varsa bloke tutarı KOBİS servisinden alınır; bisiklet ancak kilit onayından sonra kullanıma açılır.',
    ),
  ]);
}

class KobisActiveRidePage extends StatefulWidget {
  final RilloState s;
  const KobisActiveRidePage(this.s, {super.key});
  @override
  State<KobisActiveRidePage> createState() => _KobisActiveRidePageState();
}

class _KobisActiveRidePageState extends State<KobisActiveRidePage> {
  Timer? timer;
  int returnTo = 0;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.s.bikeRide;
    if (ride == null)
      return DetailPage('Sürüş tamamlandı', [
        const Text('Bisiklet geçmişinden sürüşünü inceleyebilirsin.'),
      ]);
    final duration = DateTime.now().difference(ride.started);
    final time =
        '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
    return DetailPage('Sürüşün devam ediyor', [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: rGreen,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            const Icon(Icons.pedal_bike_rounded, color: rLime, size: 42),
            const SizedBox(height: 15),
            Text(
              time,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 55,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
              ),
            ),
            const Text(
              'GEÇEN SÜRE',
              style: TextStyle(color: rBeige, fontSize: 10, letterSpacing: 1.6),
            ),
            const SizedBox(height: 20),
            Text(
              '${ride.bike} · ${ride.station}',
              style: const TextStyle(color: rBeige, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      const _SummaryPanel(
        rows: [
          ('Sürüş türü', 'Demo'),
          ('Ücret', '0,00 ₺'),
          ('Konum / mesafe takibi', 'Kapalı'),
        ],
      ),
      sectionLabel(
        'İadeni planla.',
        'Örnek iade istasyonunu seç. Gerçek sürüş kilit teslimi doğrulandığında biter.',
      ),
      DropdownButtonFormField<int>(
        initialValue: returnTo,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'İade istasyonu'),
        items: List.generate(
          widget.s.kobis.stations.length,
          (i) => DropdownMenuItem(
            value: i,
            child: Text(
              widget.s.kobis.stations[i].name,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        onChanged: (v) {
          if (v != null) setState(() => returnTo = v);
        },
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () {
          widget.s.finishBikeDemo(widget.s.kobis.stations[returnTo].name);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => KobisRideReceiptPage(ride)),
          );
        },
        child: const Text('Demo iadeyi doğrula'),
      ),
      TextButton.icon(
        onPressed: () => openKobis(context, const KobisHelpPage()),
        icon: const Icon(Icons.support_agent_rounded, size: 19),
        label: const Text('Sürüşte yardıma ihtiyacım var'),
      ),
    ]);
  }
}

class KobisRideReceiptPage extends StatelessWidget {
  final KobisDemoRide ride;
  const KobisRideReceiptPage(this.ride, {super.key});
  @override
  Widget build(BuildContext context) => DetailPage('Sürüş fişi', [
    const SizedBox(height: 12),
    const Center(
      child: CircleAvatar(
        radius: 32,
        backgroundColor: rLime,
        child: Icon(Icons.check_rounded, size: 33, color: rGreen),
      ),
    ),
    const SizedBox(height: 20),
    const Center(
      child: Text(
        'İyi ki pedalladın.',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -.7,
        ),
      ),
    ),
    const SizedBox(height: 24),
    _SummaryPanel(
      rows: [
        ('Bisiklet', ride.bike),
        ('Başlangıç', ride.station),
        ('İade', ride.returnStation ?? '—'),
        (
          'Süre',
          '${(ride.returned ?? DateTime.now()).difference(ride.started).inMinutes} dk',
        ),
        ('Ödenen tutar', '0,00 ₺'),
      ],
    ),
    const SizedBox(height: 24),
    FilledButton(
      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
      child: const Text('KOBİS’e dön'),
    ),
    const DemoNote(
      'Demo sürüş fişi. Gerçek kiralama kaydı oluşturulmadı; kartından ücret alınmadı. Bu oturumdaki bisiklet geçmişinde saklanır.',
    ),
  ]);
}

class KobisHistoryPage extends StatelessWidget {
  final RilloState s;
  const KobisHistoryPage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (c, _) => DetailPage('Bisiklet geçmişim', [
      if (s.bikeRide != null)
        InfoTile(
          icon: Icons.pedal_bike_rounded,
          title: 'Devam eden demo sürüş',
          subtitle: s.bikeRide!.bike,
          onTap: () => openKobis(context, KobisActiveRidePage(s)),
        ),
      if (s.bikeHistory.isEmpty) ...[
        const SizedBox(height: 70),
        const Icon(Icons.pedal_bike_rounded, size: 60),
        sectionLabel(
          'İlk pedalını bekliyoruz.',
          'Demo sürüşlerini tamamladığında fişleri burada görebilirsin.',
        ),
      ],
      ...s.bikeHistory.map(
        (ride) => InfoTile(
          icon: Icons.pedal_bike_rounded,
          title: '${ride.station} → ${ride.returnStation}',
          subtitle: '${ride.bike} · ${getDate(ride.started)} · Demo',
          trailing: '0,00 ₺',
          onTap: () => openKobis(context, KobisRideReceiptPage(ride)),
        ),
      ),
    ]),
  );
}

class KobisHelpPage extends StatelessWidget {
  const KobisHelpPage({super.key});
  @override
  Widget build(BuildContext context) => DetailPage('KOBİS nasıl çalışır?', [
    sectionLabel(
      'Al, pedalla, istasyona bırak.',
      'Şehirde kısa mesafeler için bisiklet.',
    ),
    const _CampaignStep(
      '01',
      'İstasyonunu seç',
      'Haritada bisikletleri veya boş iade parklarını incele. İstasyon detayını açarak müsaitliği gör.',
    ),
    const _CampaignStep(
      '02',
      'Bisikletin QR kodunu tara',
      'Ödeme ve tarife özetini kontrol et. Bu prototipte örnek kodla, ücret ödemeden demo sürüş başlatabilirsin.',
    ),
    const _CampaignStep(
      '03',
      'İadeyi kontrol et',
      'Gerçek kullanımda bisikleti uygun park ünitesine kilitle ve teslim onayını bekle. Yalnızca uygulamayı kapatmak sürüşü bitirmez.',
    ),
    info(
      'Arıza veya destek',
      'Sorunlu bir bisikletle sürüşe başlama. Gerçek sistem için KOBİS’in resmî yardım kanallarını kullan. Bu demo destek talebi göndermez.',
    ),
    const DemoNote(
      'İstasyon konumları Ruti API’den, harita OpenStreetMap’ten alınır. Konumumu kullan ile izin vererek cihaz konumuna geçebilirsin. Kamera QR okumak için kullanılır. Herhangi bir QR veya elle 12135656 kodu kiralama özetini açar. Canlı müsaitlik ve gerçek kilit bağlantısı yoktur; kiralama demodur.',
    ),
  ]);
}
