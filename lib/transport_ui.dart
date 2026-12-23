import 'dart:async';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';
import 'rillo_app.dart';
import 'kobis_camera.dart';
part 'transport_pages.dart';
part 'kobis_ui.dart';

IconData transitIcon(String line) => switch (modeForLine(line)) {
  TransitMode.bus => Icons.directions_bus_rounded,
  TransitMode.tram => Icons.tram_rounded,
  TransitMode.ferry => Icons.directions_boat_rounded,
};

class _QrDockLocation extends FloatingActionButtonLocation {
  const _QrDockLocation();
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) =>
      FloatingActionButtonLocation.centerDocked.getOffset(geometry) +
      const Offset(0, 40);
}

class TransportShell extends StatefulWidget {
  final RilloState state;
  final int initialTab;
  final bool statisticsOnly;
  const TransportShell(
    this.state, {
    this.initialTab = 0,
    this.statisticsOnly = false,
    super.key,
  });
  @override
  State<TransportShell> createState() => _TransportShellState();
}

class StatisticsPage extends TransportShell {
  const StatisticsPage(RilloState state, {super.key})
    : super(state, statisticsOnly: true);
}

class _TransportShellState extends State<TransportShell> {
  late int tab;
  String period = 'Haftalık', metric = 'Biniş';
  Timer? clock;
  RilloState get s => widget.state;
  late final PageController scopeController = PageController(
    viewportFraction: .88,
    initialPage: s.scope + 1,
  );
  @override
  void initState() {
    super.initState();
    tab = widget.initialTab;
    clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    scopeController.dispose();
    super.dispose();
  }

  void open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: s,
    builder: (c, _) => widget.statisticsOnly
        ? Scaffold(
            appBar: AppBar(title: const Text('İstatistik')),
            body: SafeArea(child: stats()),
          )
        : Scaffold(
            body: SafeArea(
              child: switch (tab) {
                0 => home(),
                1 => KobisHome(s, key: const ValueKey('bike-page')),
                2 => wallet(),
                _ => profile(),
              },
            ),
            floatingActionButtonLocation: const _QrDockLocation(),
            floatingActionButton: Tooltip(
              message: 'QR hızlı erişim',
              child: SizedBox(
                key: const ValueKey('bottom-qr'),
                width: 60,
                height: 60,
                child: Material(
                  color: rGreen,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => open(QrCardsPage(s, initial: s.card)),
                    child: const Center(
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        color: Colors.white,
                        size: 31,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF0F1ED))),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  key: const ValueKey('bottom-bar'),
                  height: 80,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        nav('Anasayfa', Icons.home_rounded, 0),
                        nav('Bisiklet', Icons.pedal_bike_rounded, 1),
                        const Expanded(child: SizedBox()),
                        nav('Cüzdan', Icons.account_balance_wallet_outlined, 2),
                        nav('Profil', Icons.account_circle_outlined, 3),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
  );
  Widget nav(String name, IconData icon, int i) => Expanded(
    child: Semantics(
      label: name,
      selected: tab == i,
      child: Tooltip(
        message: name,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => setState(() => tab = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 44,
                  height: 36,
                  child: Center(
                    child: Icon(
                      icon,
                      size: 25,
                      color: tab == i ? rGreen : const Color(0xFF969C92),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: 1,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: tab == i
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: tab == i ? rGreen : const Color(0xFF969C92),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Widget page(List<Widget> children) => ListView(
    key: PageStorageKey('tab-$tab'),
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
    children: children,
  );
  Widget title(String text, {Widget? action}) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -.7,
            ),
          ),
        ),
        if (action != null) action,
      ],
    ),
  );
  Widget heading(String text, {Widget? action}) => Padding(
    padding: const EdgeInsets.only(top: 23, bottom: 13),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        if (action != null) action,
      ],
    ),
  );
  Widget avatar(double radius) => CircleAvatar(
    radius: radius,
    backgroundImage: const AssetImage('assets/halil-avatar.png'),
  );
  Widget home() {
    final now = DateTime.now();
    return page([
      Row(
        children: [
          avatar(23),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: const TextStyle(fontSize: 11)),
                const SizedBox(height: 3),
                Text(
                  greeting(now),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Bildirimler',
            style: IconButton.styleFrom(
              backgroundColor: rLime,
              foregroundColor: rGreen,
              minimumSize: const Size(42, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            onPressed: notificationsPage,
            icon: const Icon(Icons.notifications_none, size: 22),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [rLime, Color(0xFFC8EB42)]),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Hesap Bakiyesi', style: TextStyle(fontSize: 13)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .32),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('TL', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                s.preferences['hideBalance']! ? '•••• ₺' : tl(s.account),
                style: const TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.3,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hesap •••• 4023',
                    style: TextStyle(fontSize: 10),
                  ),
                ),
                Text(
                  s.preferences['hideBalance']!
                      ? 'Kartlarla toplam •••• ₺'
                      : 'Kartlarla toplam ${tl(s.total)}',
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: pill('Aktar', Icons.swap_horiz, transferSheet)),
          const SizedBox(width: 8),
          Expanded(child: pill('Bakiye Ekle', Icons.add, loadSheet)),
          const SizedBox(width: 8),
          Expanded(child: pill('Diğer', Icons.grid_view_rounded, more)),
        ],
      ),
      const SizedBox(height: 16),
      CityAnnouncements(s),
      heading(
        'Son hareketler',
        action: TextButton(
          onPressed: () => open(HistoryPage(s)),
          child: const Text('Tümü', style: TextStyle(fontSize: 11)),
        ),
      ),
      ...s.events.take(2).map(eventTile),
      ...s.rides.where((r) => r.at.isBefore(now)).take(3).map(rideTile),
    ]);
  }

  Widget pill(String text, IconData icon, VoidCallback tap) =>
      FilledButton.icon(
        onPressed: tap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 42),
          padding: const EdgeInsets.symmetric(horizontal: 7),
        ),
        icon: Icon(icon, size: 16),
        label: Text(text, style: const TextStyle(fontSize: 10)),
      );
  Widget eventTile(WalletEvent e) => InfoTile(
    icon: Icons.swap_horiz,
    title: e.title,
    subtitle: e.detail,
    trailing: tl(e.amount),
    onTap: () => open(
      DetailPage('İşlem bilgileri', [
        info('İşlem', e.title),
        info('Hesap / kart', e.detail),
        info('Tutar', tl(e.amount)),
        info('Durum', 'Tamamlandı • yerel demo'),
      ]),
    ),
  );
  Widget rideTile(Ride r) => InfoTile(
    icon: transitIcon(r.line),
    title: r.line,
    subtitle: '${getDate(r.at)} • ${cardNames[r.card]}',
    trailing: '−${tl(r.fare)}',
    onTap: () => open(
      DetailPage('Yolculuk detayı', [
        info('Hat', r.line),
        info('Kart', cardNames[r.card]),
        info('Tarih', getDate(r.at)),
        info('Biniş ücreti', tl(r.fare)),
        const DemoNote('Örnek yolculuk verisi; resmî ulaşım kaydı değildir.'),
      ]),
    ),
  );
  Widget wallet() => page([
    title(
      'Cüzdan',
      action: IconButton(
        tooltip: 'Kart seçenekleri',
        onPressed: cardsSheet,
        icon: const Icon(Icons.add_circle),
      ),
    ),
    Row(
      children: [
        Expanded(
          child: Text(
            cardNames[s.card],
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        const Icon(Icons.swipe, size: 17),
        const SizedBox(width: 5),
        const Text('Kaydırarak değiştir', style: const TextStyle(fontSize: 10)),
      ],
    ),
    const SizedBox(height: 13),
    GestureDetector(
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0).abs() < 50) return;
        s.card = (s.card + ((d.primaryVelocity ?? 0) < 0 ? 1 : 2)) % 3;
        s.changed();
      },
      child: RilloCardStack(
        selected: s.card,
        onSelected: (i) {
          s.card = i;
          s.changed();
        },
      ),
    ),
    const SizedBox(height: 13),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        3,
        (i) => InkWell(
          onTap: () {
            s.card = i;
            s.changed();
          },
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 5,
              width: s.card == i ? 24 : 10,
              decoration: BoxDecoration(
                color: s.card == i ? rGreen : rBeige,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 15),
    Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: rGrey,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kart bilgileri',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                s.frozen ? 'Dondurulmuş' : 'Kullanıma açık',
                style: TextStyle(
                  fontSize: 10,
                  color: s.frozen ? Colors.red : rGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          const Text('Kart numarası', style: TextStyle(fontSize: 10)),
          Row(
            children: [
              Expanded(
                child: Text(
                  cardNumber(s.card, masked: !s.showNumber),
                  style: const TextStyle(fontSize: 14, letterSpacing: 1),
                ),
              ),
              IconButton(
                tooltip: 'Kart numarasını göster',
                onPressed: () {
                  s.showNumber = !s.showNumber;
                  s.changed();
                },
                icon: Icon(
                  s.showNumber
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                ),
              ),
            ],
          ),
          const Divider(),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kullanılabilir bakiye',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Text(
                tl(s.balanceOf(s.card)),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: freezeSheet,
            icon: Icon(s.frozen ? Icons.lock_open : Icons.ac_unit, size: 17),
            label: Text(s.frozen ? 'Kartı Kullanıma Aç' : 'Kartı Dondur'),
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: s.frozen ? null : () => loadSheet(target: s.card),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Bakiye Ekle', style: TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => open(QrCardsPage(s, initial: s.card)),
            icon: const Icon(Icons.qr_code, size: 18),
            label: const Text('QR Kart', style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    ),
    const DemoNote(
      'Kartı dondurma ve açma işlemleri şifre + SMS kodu ile doğrulanır. Bu prototip gerçek SMS göndermez.',
    ),
  ]);
  Widget scopePicker() => SizedBox(
    height: 185,
    child: PageView.builder(
      key: const PageStorageKey('scope-picker'),
      controller: scopeController,
      itemCount: 4,
      onPageChanged: (i) {
        s.scope = i - 1;
        if (i > 0) s.card = i - 1;
        s.changed();
      },
      itemBuilder: (c, i) => Padding(
        padding: const EdgeInsets.only(right: 9),
        child: i == 0
            ? Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: rLime,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Toplam',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      child: Text(
                        tl(s.total),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Hesap + tüm kartlar',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: 290,
                          child: RilloBankCard(i - 1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${cardNames[i - 1]} • ${tl(s.balanceOf(i - 1))}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
      ),
    ),
  );
  Widget stats() {
    final now = DateTime.now(),
        day = DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        );
    final week = day.subtract(Duration(days: day.weekday - 1)),
        month = DateTime(now.year, now.month);
    final todays = s.scopedRides
        .where((r) => !r.at.isBefore(day) && r.at.isBefore(now))
        .length;
    final start = period == 'Haftalık'
        ? day.subtract(const Duration(days: 6))
        : period == 'Aylık'
        ? day.subtract(const Duration(days: 29))
        : DateTime(now.year, now.month - 11);
    final list = s.scopedRides
        .where((r) => !r.at.isBefore(start) && r.at.isBefore(now))
        .toList();
    final buckets = List<double>.filled(
      period == 'Haftalık'
          ? 7
          : period == 'Aylık'
          ? 30
          : 12,
      0,
    );
    for (final r in list) {
      final index = period == 'Yıllık'
          ? (r.at.year - start.year) * 12 + r.at.month - start.month
          : r.at.difference(start).inDays;
      if (index >= 0 && index < buckets.length)
        buckets[index] += metric == 'Biniş' ? 1 : r.fare / 100;
    }
    final lines = <String, List<int>>{};
    for (final r in list) {
      final value = lines.putIfAbsent(r.line, () => [0, 0]);
      value[0]++;
      value[1] += r.fare;
    }
    final ranked = lines.entries.toList()
      ..sort((a, b) => b.value[0].compareTo(a.value[0]));
    return page([
      if (!widget.statisticsOnly) title('İstatistik'),
      scopePicker(),
      const SizedBox(height: 15),
      Center(
        child: Text(
          s.scope < 0 ? 'Toplam • hesap ve tüm kartlar' : cardNames[s.scope],
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      heading('Seyahat özeti'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          statTile('Bugün', '$todays biniş'),
          statTile('Bu hafta', tl(s.spendSince(week))),
          statTile('Bu ay', tl(s.spendSince(month))),
        ],
      ),
      heading(
        'Yolculuk analizi',
        action: PopupMenuButton<String>(
          tooltip: 'Grafik dönemi',
          initialValue: period,
          onSelected: (v) => setState(() => period = v),
          itemBuilder: (_) => [
            'Haftalık',
            'Aylık',
            'Yıllık',
          ].map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Text(period, style: const TextStyle(fontSize: 11)),
                const Icon(Icons.keyboard_arrow_down, size: 17),
              ],
            ),
          ),
        ),
      ),
      Wrap(
        spacing: 6,
        children: ['Haftalık', 'Aylık', 'Yıllık']
            .map(
              (v) => ChoiceChip(
                label: Text(v, style: const TextStyle(fontSize: 10)),
                selected: period == v,
                onSelected: (_) => setState(() => period = v),
                showCheckmark: false,
                selectedColor: rLime,
                side: BorderSide.none,
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text(
              metric == 'Biniş'
                  ? (period == 'Yıllık'
                        ? 'Aylık biniş toplamı'
                        : 'Günlük biniş sayısı')
                  : 'Ulaşım harcaması (TL)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => setState(
              () => metric = metric == 'Biniş' ? 'Harcama' : 'Biniş',
            ),
            child: Text(
              metric == 'Biniş' ? 'Harcamayı göster' : 'Binişleri göster',
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
      SizedBox(
        height: 175,
        child: CustomPaint(
          painter: TravelChart(buckets, period, metric, start),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        '${list.length} biniş • ${tl(list.fold<int>(0, (a, r) => a + r.fare))}',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      heading('En çok kullandığın hatlar'),
      if (ranked.isEmpty) const DemoNote('Bu dönem için yolculuk bulunmuyor.'),
      ...ranked.map(
        (e) => InfoTile(
          icon: transitIcon(e.key),
          title: e.key,
          subtitle:
              '${e.value[0]} biniş • ${s.scope < 0 ? 'Tüm kartlar' : cardNames[s.scope]}',
          trailing: tl(e.value[1]),
          onTap: () => open(
            LinePage(e.key, list.where((r) => r.line == e.key).toList()),
          ),
        ),
      ),
      heading(
        'Aylık Hedef',
        action: TextButton(
          onPressed: goalSheet,
          child: const Text('Düzenle', style: TextStyle(fontSize: 11)),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: rGrey,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tl(s.monthlyGoal),
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Aylık ulaşım bütçesi',
              style: const TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: (s.spendSince(month) / s.monthlyGoal).clamp(0.0, 1.0),
                color: rGreen,
                backgroundColor: rBeige,
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Kalan bütçe: ${tl((s.monthlyGoal - s.spendSince(month)).clamp(0, s.monthlyGoal))}',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
      const DemoNote(
        'Grafikler ve hat kayıtları örnek verilerdir; resmî ulaşım verisi değildir.',
      ),
    ]);
  }

  Widget statTile(String title, String value) => Container(
    width: 105,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: rGrey,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 10)),
        const SizedBox(height: 7),
        FittedBox(
          child: Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
  Widget profile() => page([
    title('Profil', action: const KocaeliWordmark(size: 18)),
    Center(child: avatar(43)),
    const SizedBox(height: 14),
    Center(
      child: Text(
        s.name,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
    ),
    const SizedBox(height: 5),
    Center(child: Text(s.email, style: const TextStyle(fontSize: 12))),
    heading('Hesabım'),
    item('İstatistik', Icons.bar_chart_rounded, () => open(StatisticsPage(s))),
    item('Kişisel bilgilerim', Icons.person_outline, personalSheet),
    item('Güvenlik ve gizlilik', Icons.shield_outlined, securityPage),
    item(
      'Bildirim tercihleri',
      Icons.notifications_outlined,
      notificationSettings,
    ),
    item('Kartlarım ve hesaplarım', Icons.credit_card, cardsSheet),
    heading('Destek'),
    item('Yardım merkezi', Icons.help_outline, helpPage),
    item(
      'Uygulama hakkında',
      Icons.info_outline,
      () => open(const AboutTransportPage()),
    ),
  ]);
  Widget item(String text, IconData icon, VoidCallback tap) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: rBeige,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: 20),
    ),
    title: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    trailing: const Icon(Icons.chevron_right, size: 19),
    onTap: tap,
  );
  void sheet(Widget body) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          MediaQuery.viewInsetsOf(c).bottom + 24,
        ),
        child: body,
      ),
    ),
  );
  void more() => sheet(
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetHeading(
          'Cüzdan işlemleri',
          'Yolculuğun için ihtiyacın olan her şey.',
          Icons.grid_view_rounded,
        ),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: rGreen,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Toplam kullanılabilir',
                  style: TextStyle(color: rBeige, fontSize: 12),
                ),
              ),
              Text(
                tl(s.total),
                style: const TextStyle(
                  color: rLime,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ActionTile(
          icon: Icons.qr_code_2,
          title: 'QR Kartlar',
          subtitle: 'Dijital kartını seç, QR kodunu göster.',
          tap: () {
            Navigator.pop(context);
            open(QrCardsPage(s, initial: s.card));
          },
        ),
        ActionTile(
          icon: Icons.swap_horiz,
          title: 'Bakiye Aktarımı',
          subtitle: 'Hesabın ve kartların arasında aktarım yap.',
          tap: () {
            Navigator.pop(context);
            transferSheet();
          },
        ),
        ActionTile(
          icon: Icons.credit_card,
          title: 'Kartlarım ve Hesabım',
          subtitle: 'Bakiyeleri ve kart durumlarını yönet.',
          tap: () {
            Navigator.pop(context);
            cardsSheet();
          },
        ),
      ],
    ),
  );
  void transferSheet() => open(BalanceTransferPage(s));
  void loadSheet({int target = -1}) =>
      open(BalanceLoadPage(s, initialTarget: target));

  void freezeSheet() {
    final target = s.card,
        password = TextEditingController(),
        code = TextEditingController();
    var step = 0;
    String? error;
    sheet(
      StatefulBuilder(
        builder: (c, refresh) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeading(
              s.frozen ? 'Kartı Kullanıma Aç' : 'Kartı Dondur',
              cardNames[target],
              Icons.shield_outlined,
            ),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: step == 0 ? .5 : 1,
                    color: rGreen,
                    backgroundColor: rBeige,
                  ),
                ),
                const SizedBox(width: 12),
                Text('${step + 1} / 2', style: const TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              step == 0 ? 'Hesap şifreni doğrula' : 'SMS kodunu doğrula',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              step == 0
                  ? 'Kart güvenliği için hesap şifren gerekiyor.'
                  : '${s.phone} numarasına ait demo kodunu gir.',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 18),
            if (step == 0)
              TextField(
                key: const ValueKey('freeze-password'),
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Hesap şifresi'),
              )
            else
              TextField(
                key: const ValueKey('freeze-sms'),
                controller: code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'SMS doğrulama kodu',
                ),
              ),
            if (error != null) errorText(error!),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (step == 0) {
                  if (password.text != '123456') {
                    refresh(() => error = 'Şifre hatalı.');
                    return;
                  }
                  refresh(() {
                    step = 1;
                    error = null;
                  });
                  return;
                }
                final message = s.verifyFreeze(
                  target,
                  password.text,
                  code.text,
                );
                if (message != null) {
                  refresh(() => error = message);
                  return;
                }
                Navigator.pop(context);
                success(
                  s.frozenCards[target]
                      ? 'Kart donduruldu'
                      : 'Kart kullanıma açıldı',
                  cardNames[target],
                );
              },
              child: Text(step == 0 ? 'Devam Et' : 'İşlemi Doğrula'),
            ),
            const DemoNote(
              'Gerçek SMS gönderilmez. Demo şifresi: 123456\nDemo SMS kodu: 654321. Kodlar bu prototip içindir.',
            ),
          ],
        ),
      ),
    );
  }

  void cardsSheet() => open(
    CardManagementPage(
      s,
      onFreeze: (i) {
        s.card = i;
        freezeSheet();
      },
    ),
  );

  void goalSheet() {
    final input = TextEditingController(text: '${s.monthlyGoal ~/ 100}');
    String? error;
    sheet(
      StatefulBuilder(
        builder: (c, refresh) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHeading(
              'Aylık ulaşım bütçesi',
              'Harcamaların için bir sınır belirle.',
              Icons.savings_outlined,
            ),
            TextField(
              controller: input,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Aylık bütçe',
                suffixText: 'TL',
              ),
            ),
            if (error != null) errorText(error!),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                final value = parseCents(input.text);
                if (value == null || value < 100) {
                  refresh(() => error = 'En az 1 TL bütçe girin.');
                  return;
                }
                s.monthlyGoal = value;
                s.changed();
                Navigator.pop(context);
              },
              child: const Text('Hedefi Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void personalSheet() => open(PersonalInformationPage(s));

  void notificationsPage() => open(NotificationCenterPage(s));
  void securityPage() => open(SecurityPrivacyPage(s, manageCards: cardsSheet));
  void notificationSettings() => open(PreferencesPage(s));
  void helpPage() => open(const HelpCenterPage());
  void success(String title, String detail) => open(
    DetailPage(title, [
      const SizedBox(height: 25),
      const Center(
        child: CircleAvatar(
          radius: 38,
          backgroundColor: rLime,
          child: Icon(Icons.check, color: rGreen, size: 39),
        ),
      ),
      const SizedBox(height: 22),
      Text(
        detail,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 25),
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tamam'),
      ),
    ]),
  );
}

int? parseCents(String raw) {
  if (!RegExp(r'^\d+(?:[.,]\d{1,2})?$').hasMatch(raw.trim())) return null;
  final value = double.tryParse(raw.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value <= 0 || value > 1000000)
    return null;
  return (value * 100).round();
}

Widget errorText(String text) => Padding(
  padding: const EdgeInsets.only(top: 12),
  child: Text(text, style: const TextStyle(color: Colors.red, fontSize: 12)),
);
Widget info(String title, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 13),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(fontSize: 11, color: rGreen.withValues(alpha: .65)),
      ),
      const SizedBox(height: 7),
      Text(value, style: const TextStyle(fontSize: 14, height: 1.6)),
    ],
  ),
);

class DemoNote extends StatelessWidget {
  final String text;
  const DemoNote(this.text, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 15),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        height: 1.6,
        color: rGreen.withValues(alpha: .65),
      ),
    ),
  );
}

class SheetHeading extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const SheetHeading(this.title, this.subtitle, this.icon, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: rLime,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, size: 25),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(fontSize: 11, height: 1.5)),
            ],
          ),
        ),
      ],
    ),
  );
}

class ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback tap;
  const ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tap,
    super.key,
  });
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: rGrey,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 24),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, height: 1.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

class InfoTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final String? trailing;
  final VoidCallback? onTap;
  const InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    super.key,
  });
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: rGrey,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: rGreen,
                child: Icon(icon, color: rBeige, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 9, height: 1.5),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 7),
                Text(
                  trailing!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class DetailPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const DetailPage(this.title, this.children, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.all(22), children: children),
    ),
  );
}

class HistoryPage extends StatelessWidget {
  final RilloState s;
  const HistoryPage(this.s, {super.key});
  @override
  Widget build(BuildContext c) => DetailPage('Hesap hareketleri', [
    ...s.events.map(
      (e) => InfoTile(
        icon: Icons.swap_horiz,
        title: e.title,
        subtitle: e.detail,
        trailing: tl(e.amount),
      ),
    ),
    ...s.rides
        .where((r) => r.at.isBefore(DateTime.now()))
        .take(25)
        .map(
          (r) => InfoTile(
            icon: transitIcon(r.line),
            title: r.line,
            subtitle: '${getDate(r.at)} • ${cardNames[r.card]}',
            trailing: tl(r.fare),
          ),
        ),
  ]);
}

class LinePage extends StatelessWidget {
  final String line;
  final List<Ride> rides;
  const LinePage(this.line, this.rides, {super.key});
  @override
  Widget build(BuildContext c) => DetailPage('Hat kullanımı', [
    Text(
      line,
      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
    ),
    info(
      'Seçili dönemde',
      '${rides.length} biniş • ${tl(rides.fold(0, (a, r) => a + r.fare))}',
    ),
    ...rides
        .take(25)
        .map(
          (r) => InfoTile(
            icon: transitIcon(r.line),
            title: cardNames[r.card],
            subtitle: getDate(r.at),
            trailing: tl(r.fare),
          ),
        ),
  ]);
}

class TravelChart extends CustomPainter {
  final List<double> values;
  final String period, metric;
  final DateTime start;
  const TravelChart(this.values, this.period, this.metric, this.start);
  @override
  void paint(Canvas c, Size s) {
    final max = values.fold<double>(1, (a, b) => a > b ? a : b);
    final width = s.width / values.length;
    final paint = Paint();
    for (var i = 0; i < values.length; i++) {
      final h = (s.height - 40) * values[i] / max;
      paint.color = i == values.length - 1
          ? rLime
          : i.isEven
          ? rGreen
          : rBeige;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * width + 2,
            s.height - 25 - h,
            (width - 4).clamp(2, 40),
            h,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
      if (values.length <= 12 || i % 5 == 0) {
        final t = TextPainter(
          text: TextSpan(
            text: period == 'Yıllık'
                ? '${DateTime(start.year, start.month + i).month}. ay'
                : '${start.add(Duration(days: i)).day}',
            style: const TextStyle(
              fontFamily: 'RilloSans',
              fontSize: 8,
              color: rGreen,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        t.paint(c, Offset(i * width + width / 2 - t.width / 2, s.height - 16));
      }
    }
    final text = TextPainter(
      text: TextSpan(
        text:
            'Maks. ${max.toStringAsFixed(metric == 'Biniş' ? 0 : 2)} ${metric == 'Biniş' ? 'biniş' : 'TL'}',
        style: const TextStyle(
          fontFamily: 'RilloSans',
          fontSize: 9,
          color: rGreen,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(c, const Offset(0, 0));
  }

  @override
  bool shouldRepaint(TravelChart old) =>
      !listEquals(old.values, values) ||
      old.metric != metric ||
      old.period != period ||
      old.start != start;
}

class QrCardsPage extends StatefulWidget {
  final RilloState state;
  final int initial;
  const QrCardsPage(this.state, {this.initial = 2, super.key});
  @override
  State<QrCardsPage> createState() => _QrCardsPageState();
}

class _QrCardsPageState extends State<QrCardsPage> {
  late int card;
  late DateTime expiry;
  late String token;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    card = widget.initial;
    renew();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void renew() {
    expiry = DateTime.now().add(const Duration(seconds: 60));
    token = 'KOCAELI-DEMO-QR|$card|${expiry.microsecondsSinceEpoch}';
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final seconds = expiry.difference(DateTime.now()).inSeconds.clamp(0, 60);
    return Scaffold(
      appBar: AppBar(title: const Text('QR Kartlar')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (c, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 6,
              children: List.generate(
                3,
                (i) => ChoiceChip(
                  label: Text(
                    cardNames[i],
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: card == i,
                  selectedColor: rLime,
                  onSelected: (_) => setState(() {
                    card = i;
                    renew();
                  }),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: rLime,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: widget.state.frozenCards[card]
                          ? const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.ac_unit, size: 40),
                                  SizedBox(height: 12),
                                  Text('Kart dondurulmuş'),
                                ],
                              ),
                            )
                          : seconds == 0
                          ? const Center(child: Text('Kodun süresi doldu'))
                          : QrImageView(
                              data: token,
                              backgroundColor: Colors.white,
                              semanticsLabel: 'Demo QR kart',
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    cardNames[card],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    tl(widget.state.balanceOf(card)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kod $seconds saniye geçerli',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 15),
                  FilledButton.icon(
                    onPressed: widget.state.frozenCards[card]
                        ? null
                        : () => setState(renew),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Kodu Yenile'),
                  ),
                ],
              ),
            ),
            const DemoNote(
              'Yalnızca demo QR kodu. Gerçek ulaşımda geçerli değildir. Gerçek kart veya bilet verisi içermez.',
            ),
          ],
        ),
      ),
    );
  }
}
