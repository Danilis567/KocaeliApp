part of 'transport_ui.dart';

class NotificationCenterPage extends StatelessWidget {
  final RilloState s;
  const NotificationCenterPage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (c, _) {
      final hour = DateTime.now().hour;
      final quiet = s.preferences['quietHours']! && (hour >= 22 || hour < 8);
      final low = List.generate(
        3,
        (i) => i,
      ).where((i) => s.balanceOf(i) < s.lowBalanceLimit);
      final items = <Widget>[
        if (s.notifications && s.preferences['lowBalance']!)
          ...low.map(
            (i) => InfoTile(
              icon: Icons.account_balance_wallet_outlined,
              title: '${cardNames[i]} bakiyesi azalıyor',
              subtitle:
                  '${tl(s.balanceOf(i))} · Uyarı eşiği ${tl(s.lowBalanceLimit)}',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => BalanceLoadPage(s, initialTarget: i),
                ),
              ),
            ),
          ),
        if (s.notifications && s.preferences['journeys']!)
          ...s.events
              .take(10)
              .map(
                (e) => InfoTile(
                  icon: Icons.check_circle_outline,
                  title: e.title,
                  subtitle: '${e.detail} · ${tl(e.amount)}',
                ),
              ),
        if (s.notifications && s.preferences['disruptions']!)
          const InfoTile(
            icon: Icons.info_outline,
            title: 'Ulaşım duyuruları',
            subtitle:
                'Canlı hat ve sefer bildirimi bağlı değil. Kampanyalar alanında ulaşım avantajlarını inceleyebilirsin.',
          ),
        if (s.notifications && s.preferences['campaigns']! && !quiet)
          InfoTile(
            icon: Icons.local_activity_outlined,
            title: cityAnnouncements.first.title,
            subtitle: 'Örnek kampanya · gerçek indirim tanımlanmaz.',
          ),
      ];
      return DetailPage('Bildirimler', [
        sectionLabel(
          'Gözün burada olsun.',
          'Bildirim kategorileri tercihlerine göre gösterilir.',
        ),
        if (items.isEmpty)
          const InfoTile(
            icon: Icons.notifications_none,
            title: 'Yeni bildirimin yok',
            subtitle:
                'Tercihlerini değiştirebilir veya daha sonra tekrar bakabilirsin.',
          ),
        ...items,
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => PreferencesPage(s)),
          ),
          child: const Text('Bildirim tercihlerini düzenle'),
        ),
        const DemoNote(
          'Bu listede yerel işlemler ve örnek içerikler gösterilir. Cihaz bildirimi gönderilmez.',
        ),
      ]);
    },
  );
}

Widget sectionLabel(String title, String subtitle) => Padding(
  padding: const EdgeInsets.only(top: 10, bottom: 18),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -.6,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF737C6C),
          height: 1.5,
        ),
      ),
    ],
  ),
);

class WalletSelection extends StatelessWidget {
  final RilloState state;
  final int value;
  final String label;
  final ValueChanged<int> onChanged;
  const WalletSelection(
    this.state, {
    required this.value,
    required this.label,
    required this.onChanged,
    super.key,
  });
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    key: ValueKey('$label-$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: List.generate(4, (n) => n - 1)
        .map(
          (i) => DropdownMenuItem(
            value: i,
            child: Text(
              '${state.walletName(i)} · ${tl(state.balanceOf(i))}${i >= 0 && state.frozenCards[i] ? ' · Dondurulmuş' : ''}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        )
        .toList(),
    onChanged: (v) {
      if (v != null) onChanged(v);
    },
  );
}

class BalanceTransferPage extends StatefulWidget {
  final RilloState state;
  const BalanceTransferPage(this.state, {super.key});
  @override
  State<BalanceTransferPage> createState() => _BalanceTransferPageState();
}

class _BalanceTransferPageState extends State<BalanceTransferPage> {
  final amount = TextEditingController();
  int from = -1;
  late int to = widget.state.card;
  String? error;
  RilloState get s => widget.state;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> confirm() async {
    final value = parseCents(amount.text);
    String? problem;
    if (value == null) {
      problem = 'Geçerli bir tutar girin.';
    } else if (from == to) {
      problem = 'Kaynak ve hedef farklı olmalı.';
    } else if ((from >= 0 && s.frozenCards[from]) ||
        (to >= 0 && s.frozenCards[to])) {
      problem = 'Dondurulmuş kartla aktarım yapılamaz.';
    } else if (value > s.balanceOf(from)) {
      problem = 'Kaynak bakiyesi yetersiz.';
    }
    if (problem != null) {
      setState(() => error = problem);
      return;
    }
    FocusScope.of(context).unfocus();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Aktarımı kontrol et'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tl(value!),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            Text('${s.walletName(from)} → ${s.walletName(to)}'),
            const SizedBox(height: 12),
            const Text(
              'İşlem ücreti: 0,00 ₺\nYalnızca demo bakiyeleri güncellenir.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Düzenle'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Aktarımı Tamamla'),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    final result = s.transfer(from, to, value!);
    if (result != null) {
      setState(() => error = result);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TransactionReceiptPage(
          title: 'Aktarım tamamlandı',
          amount: value,
          source: s.walletName(from),
          target: s.walletName(to),
          balance: s.balanceOf(to),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bakiye aktarımı')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: s,
        builder: (c, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            sectionLabel(
              'Bakiyen, ihtiyaç duyduğun yerde.',
              'Hesabın ve kayıtlı ulaşım kartların arasında aktarım yap.',
            ),
            WalletSelection(
              s,
              value: from,
              label: 'Nereden',
              onChanged: (v) => setState(() {
                from = v;
                error = null;
              }),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton.filledTonal(
                tooltip: 'Kaynak ve hedefi değiştir',
                onPressed: () => setState(() {
                  final old = from;
                  from = to;
                  to = old;
                  error = null;
                }),
                icon: const Icon(Icons.swap_vert),
              ),
            ),
            WalletSelection(
              s,
              value: to,
              label: 'Nereye',
              onChanged: (v) => setState(() {
                to = v;
                error = null;
              }),
            ),
            const SizedBox(height: 24),
            TextField(
              key: const ValueKey('transfer-amount'),
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => error = null),
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                labelText: 'Aktarılacak tutar',
                suffixText: 'TL',
                hintText: '0,00',
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(
                  () => amount.text = (s.balanceOf(from) / 100)
                      .toStringAsFixed(2)
                      .replaceAll('.', ','),
                ),
                child: const Text('Bakiyenin tamamını kullan'),
              ),
            ),
            _SummaryPanel(
              rows: [
                ('Kullanılabilir bakiye', tl(s.balanceOf(from))),
                ('İşlem ücreti', '0,00 ₺'),
                (
                  'Hedefin yeni bakiyesi',
                  tl(s.balanceOf(to) + (parseCents(amount.text) ?? 0)),
                ),
              ],
            ),
            if (error != null) errorText(error!),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: confirm,
              child: const Text('Aktarımı Onayla'),
            ),
            const DemoNote(
              'Demo işlem. Gerçek para aktarılmaz; kartlar arasında aktarım bu prototip için modellenmiştir.',
            ),
          ],
        ),
      ),
    ),
  );
}

class _SummaryPanel extends StatelessWidget {
  final List<(String, String)> rows;
  const _SummaryPanel({required this.rows});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: rGrey,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: rows
          .map(
            (row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(row.$1, style: const TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    row.$2,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    ),
  );
}

class BalanceLoadPage extends StatefulWidget {
  final RilloState state;
  final int initialTarget;
  const BalanceLoadPage(this.state, {this.initialTarget = -1, super.key});
  @override
  State<BalanceLoadPage> createState() => _BalanceLoadPageState();
}

class _BalanceLoadPageState extends State<BalanceLoadPage> {
  final amount = TextEditingController();
  late int target = widget.initialTarget;
  bool review = false, consent = false;
  String? error;
  RilloState get s => widget.state;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  void next() {
    final value = parseCents(amount.text);
    if (value == null || value < 100 || value > 200000) {
      setState(() => error = '1–2.000 TL arasında bir tutar girin.');
      return;
    }
    if (target >= 0 && s.frozenCards[target]) {
      setState(() => error = 'Bu kart dondurulmuş. Önce kullanıma açın.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      review = true;
      error = null;
    });
  }

  void pay() {
    if (!consent) return;
    final value = parseCents(amount.text)!;
    final result = s.load(target, value);
    if (result != null) {
      setState(() => error = result);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TransactionReceiptPage(
          title: 'Bakiye eklendi',
          amount: value,
          source: 'Demo ödeme kartı • 4242',
          target: s.walletName(target),
          balance: s.balanceOf(target),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(review ? 'Yükleme özeti' : 'Bakiye ekle')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: review ? 1 : .5,
                  color: rGreen,
                  backgroundColor: rBeige,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                review ? '2 / 2' : '1 / 2',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 16),
          sectionLabel(
            review ? 'Son bir kontrol.' : 'Yolculuğa hazır ol.',
            review
                ? 'Yüklenecek tutarı ve kartını kontrol et.'
                : 'Önce kartını, sonra yüklemek istediğin tutarı seç.',
          ),
          if (!review) ...[
            WalletSelection(
              s,
              value: target,
              label: 'Yüklenecek hesap / kart',
              onChanged: (v) => setState(() {
                target = v;
                error = null;
              }),
            ),
            const SizedBox(height: 18),
            if (target >= 0)
              RilloBankCard(target, compact: true)
            else
              _SummaryPanel(
                rows: [
                  ('Kocaeli hesabım', '•••• 4023'),
                  ('Mevcut bakiye', tl(s.account)),
                ],
              ),
            const SizedBox(height: 24),
            TextField(
              key: const ValueKey('load-amount'),
              controller: amount,
              onChanged: (_) => setState(() => error = null),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                labelText: 'Yüklenecek tutar',
                hintText: '0,00',
                suffixText: 'TL',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [50, 100, 200, 500]
                  .map(
                    (v) => ChoiceChip(
                      label: Text('$v TL'),
                      selected: parseCents(amount.text) == v * 100,
                      onSelected: (_) => setState(() {
                        amount.text = '$v';
                        error = null;
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ödeme yöntemi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.credit_card_rounded),
              title: Text(
                'Demo ödeme kartı • 4242',
                style: TextStyle(fontSize: 13),
              ),
              subtitle: Text(
                'Test yöntemi · gerçek kart bilgisi gerekmez',
                style: TextStyle(fontSize: 11),
              ),
              trailing: Icon(Icons.check_circle, color: rGreen),
            ),
          ] else ...[
            _SummaryPanel(
              rows: [
                ('Yüklenecek kart', s.walletName(target)),
                ('Ödeme yöntemi', 'Demo kart • 4242'),
                ('Yükleme tutarı', tl(parseCents(amount.text)!)),
                ('İşlem ücreti', '0,00 ₺'),
                (
                  'Yeni bakiye',
                  tl(s.balanceOf(target) + parseCents(amount.text)!),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => setState(() {
                review = false;
                consent = false;
              }),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Kartı veya tutarı düzenle'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              onChanged: (v) => setState(() => consent = v!),
              title: const Text(
                'Demo yüklemeyi onaylıyorum.',
                style: TextStyle(fontSize: 13),
              ),
              subtitle: const Text(
                'Gerçek ödeme alınmaz. Yalnızca bu cihazdaki bakiye değişir.',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ],
          if (error != null) errorText(error!),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: review ? (consent ? pay : null) : next,
            child: Text(review ? 'Yüklemeyi Onayla' : 'Devam Et'),
          ),
          const DemoNote(
            'Kart yükleme akışı örnektir. Banka, Kentkart veya belediye sistemine bağlı değildir.',
          ),
        ],
      ),
    ),
  );
}

class TransactionReceiptPage extends StatelessWidget {
  final String title, source, target;
  final int amount, balance;
  const TransactionReceiptPage({
    required this.title,
    required this.amount,
    required this.source,
    required this.target,
    required this.balance,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: rGrey,
    appBar: AppBar(title: const Text('İşlem fişi'), backgroundColor: rGrey),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Center(
            child: Icon(Icons.check_circle_rounded, color: rGreen, size: 42),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 28),
          Container(
            height: 9,
            decoration: BoxDecoration(
              color: rGreen,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          TweenAnimationBuilder<double>(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 1300),
            curve: Curves.easeInOutCubic,
            tween: Tween(begin: 0, end: 1),
            builder: (_, value, child) => ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: value,
                child: child,
              ),
            ),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: KocaeliWordmark(size: 33)),
                  const SizedBox(height: 14),
                  Text(
                    getDate(DateTime.now()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(),
                  ),
                  info('Kaynak', source),
                  info('Hedef', target),
                  info('Tutar', tl(amount)),
                  info('İşlem ücreti', '0,00 ₺'),
                  const Divider(),
                  info('Güncel bakiye', tl(balance)),
                  const Text(
                    'DEMO İŞLEM · ÖDEME ALINMADI',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 9, letterSpacing: 1.1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    ),
  );
}

class CityAnnouncement {
  final String category, title, summary, benefit, body;
  final IconData icon;
  final Color color;
  final List<String> conditions;
  const CityAnnouncement(
    this.category,
    this.title,
    this.summary,
    this.benefit,
    this.body,
    this.icon,
    this.color,
    this.conditions,
  );
}

const cityAnnouncements = [
  CityAnnouncement(
    'BİSİKLET AKTARMASI',
    'Yolun bisikletle devam etsin.',
    'Dijital Kartla aktar, ilk 3 km ücretsiz.',
    'İlk 3 km bizden',
    'Otobüs, Akçaray veya vapur yolculuğunu Dijital Kartınla öde. Sonraki 60 dakika içinde bisiklete geç; ilk 3 kilometre için ücret ödeme.',
    Icons.pedal_bike_rounded,
    rGreen,
    [
      'Toplu ulaşım ödemesi ve bisiklet kiralaması aynı Dijital Kart üzerinden yapılmalı.',
      'Bisiklet yolculuğu, toplu ulaşım ödemesinden sonraki 60 dakika içinde başlamalı.',
      'Her uygun aktarmada ilk 3 km ücretsizdir; ücretsiz bölüm en fazla 30 dakika sürer. Mesafe veya süre sınırından hangisine önce ulaşılırsa avantaj sona erer.',
      '3 km veya 30 dakika üzerindeki kullanım istasyonda gösterilen standart tarifeyle ücretlendirilir.',
      'Günde bir kez, takvim ayı içinde en fazla 8 yolculukta kullanılabilir. Başka indirimlerle birleştirilemez.',
      'Kampanya dönemi: 1–30 Kasım 2026. Aktif ve yeterli bakiyeli Dijital Kart gerekir. Fiziksel Tam Kart ve Öğrenci Kartı kapsam dışıdır.',
    ],
  ),
  CityAnnouncement(
    'KÜLTÜR ROTASI',
    'Şehrin ritmine katıl.',
    'Etkinliğe giderken dönüş yolculuğuna %50 destek.',
    'Dönüşün %50 indirimli',
    'Kampanyaya dahil belediye kültür etkinliğinin QR biletini göster, gidişini Dijital Kartla yap. Etkinlik bitiminden sonraki iki saat içindeki ilk dönüş binişinde ulaşım desteği kazan.',
    Icons.confirmation_number_outlined,
    Color(0xFF32533D),
    [
      'Kampanyaya dahil etkinlik bileti, aynı kullanıcı hesabına eklenmiş olmalı.',
      'Gidiş ve dönüş yolculukları Dijital Kartla ödenmeli. Dönüş desteği tek biniş için geçerlidir.',
      'Destek, dönüş ücretinin %50’si ve en fazla 20 TL’dir. Yolculuk sonrası Dijital Karta iade edilir.',
      'Ayda en fazla 2 etkinlikte geçerlidir. Etkinlik bileti bedelini kapsamaz.',
      'Kampanya dönemi: 1–30 Kasım 2026. Uygun etkinlik ve ödeme eşleştirmesi gerekir.',
    ],
  ),
  CityAnnouncement(
    'DENİZLE DEVAM',
    'İskeleye uzanan bir yol.',
    'Otobüs veya tramvaydan vapura geç, 10 TL geri al.',
    'Vapur aktarmana 10 TL',
    'Karadaki yolculuğuna denizde devam et. Otobüs veya Akçaray ödemesinden sonraki 90 dakika içinde vapura Dijital Kartınla bindiğinde 10 TL ulaşım desteği kazan.',
    Icons.directions_boat_rounded,
    Color(0xFF24544C),
    [
      'İki biniş de aynı Dijital Kartla ve en fazla 90 dakika arayla yapılmalı.',
      'Önce otobüs veya tramvay, ardından vapur yolculuğu yapılmalı; ters yöndeki aktarım kapsam dışıdır.',
      'İade vapur ücretiyle sınırlıdır; yolculuk sonrasında Dijital Karta eklenir.',
      'Günde bir kez, ayda en fazla 4 aktarmada kullanılabilir.',
      'Kampanya dönemi: 1–30 Kasım 2026. Başka ulaşım desteğiyle birleştirilemez.',
    ],
  ),
  CityAnnouncement(
    'DİJİTALLE BAŞLA',
    'İlk yüklemene küçük bir merhaba.',
    'Dijital Kartına ilk 200 TL yüklemende 20 TL hediye.',
    '200 TL yükle, 20 TL kazan',
    'Dijital Kartını yolculuğa hazırla. İlk tek seferlik 200 TL ve üzeri yüklemende 20 TL ulaşım bakiyesi kartına eklensin.',
    Icons.auto_awesome_outlined,
    Color(0xFF3C4823),
    [
      'Yeni açılan Dijital Kartın ilk bakiye yüklemesi için geçerlidir.',
      'Tek işlemde en az 200 TL yüklenmeli. Hesaplar veya kartlar arası aktarım yükleme sayılmaz.',
      'Kullanıcı başına bir kez 20 TL hediye bakiye tanımlanır; nakde çevrilemez veya başka karta aktarılamaz.',
      'Hediye bakiye 30 gün içinde ulaşım ödemelerinde kullanılmalıdır.',
      'Kampanya dönemi: 1–30 Kasım 2026. İptal edilen yükleme işlemleri kapsam dışıdır.',
    ],
  ),
];

class CityAnnouncements extends StatefulWidget {
  final RilloState state;
  const CityAnnouncements(this.state, {super.key});
  @override
  State<CityAnnouncements> createState() => _CityAnnouncementsState();
}

class _CityAnnouncementsState extends State<CityAnnouncements> {
  final controller = PageController(keepPage: false);
  int selected = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void go(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToPage(page);
    } else {
      controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 165,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          child: PageView.builder(
            key: const PageStorageKey('city-announcements'),
            controller: controller,
            itemCount: cityAnnouncements.length,
            onPageChanged: (v) => setState(() => selected = v),
            itemBuilder: (c, i) {
              final news = cityAnnouncements[i];
              return Material(
                color: news.color,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => i == 0
                          ? BikeCampaignPage(widget.state)
                          : CampaignDetailPage(widget.state, news),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                news.category,
                                style: const TextStyle(
                                  color: rLime,
                                  fontSize: 9,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                news.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                news.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: rBeige,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(news.icon, color: rLime, size: 38),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Önceki kampanya',
            visualDensity: VisualDensity.compact,
            onPressed: selected > 0 ? () => go(selected - 1) : null,
            icon: const Icon(Icons.chevron_left, size: 18),
          ),
          ...List.generate(
            cityAnnouncements.length,
            (i) => Semantics(
              selected: selected == i,
              child: Tooltip(
                message: '${i + 1}. kampanya',
                child: InkWell(
                  onTap: () => go(i),
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 30,
                    height: 36,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: selected == i ? 20 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: selected == i ? rGreen : rBeige,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sonraki kampanya',
            visualDensity: VisualDensity.compact,
            onPressed: selected < cityAnnouncements.length - 1
                ? () => go(selected + 1)
                : null,
            icon: const Icon(Icons.chevron_right, size: 18),
          ),
        ],
      ),
    ],
  );
}

Widget campaignHero(CityAnnouncement campaign) => Container(
  padding: const EdgeInsets.all(24),
  decoration: BoxDecoration(
    color: campaign.color,
    borderRadius: BorderRadius.circular(24),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(campaign.icon, color: rLime, size: 50),
      const SizedBox(height: 24),
      Text(
        campaign.category,
        style: const TextStyle(color: rLime, fontSize: 10, letterSpacing: 1.4),
      ),
      const SizedBox(height: 8),
      Text(
        campaign.benefit,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        campaign.body,
        style: const TextStyle(color: rBeige, fontSize: 12, height: 1.6),
      ),
    ],
  ),
);
Widget campaignConditions(CityAnnouncement campaign) => ExpansionTile(
  tilePadding: EdgeInsets.zero,
  title: const Text(
    'Kampanya koşulları',
    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  ),
  children: campaign.conditions
      .asMap()
      .entries
      .map(
        (entry) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${entry.key + 1}. ',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Expanded(
                child: Text(
                  entry.value,
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ),
            ],
          ),
        ),
      )
      .toList(),
);
const campaignDemoNote = DemoNote(
  'Kampanya tasarımı / demo koşulları. Gerçek indirim, bisiklet kiralama veya hediye bakiye tanımlanmaz.',
);

class BikeCampaignPage extends StatelessWidget {
  final RilloState state;
  const BikeCampaignPage(this.state, {super.key});
  @override
  Widget build(BuildContext context) => DetailPage('Bisiklete aktar', [
    campaignHero(cityAnnouncements.first),
    sectionLabel(
      'Bir biniş, bir pedal.',
      'Dijital Kartın iki yolculuğu birbirine bağlar.',
    ),
    const _CampaignStep(
      '01',
      'Dijital Kartla toplu ulaşıma bin',
      'Otobüs, Akçaray veya vapur ücretini Dijital Kartının QR koduyla öde.',
    ),
    const _CampaignStep(
      '02',
      '60 dakika içinde bisiklete geç',
      'İstasyondaki bisikleti seç. Kiralamada ödeme kartı olarak aynı Dijital Kartı kullan.',
    ),
    const _CampaignStep(
      '03',
      'İlk 3 km ücretsiz yol al',
      '30 dakika içinde tamamlanan ilk 3 kilometrelik bölüm ücretsiz. Aşan mesafe veya süre standart tarifeden devam eder.',
    ),
    const SizedBox(height: 16),
    const _SummaryPanel(
      rows: [
        ('Toplu ulaşım ödemesi', '08.00'),
        ('Bisiklete başlangıç', '08.25'),
        ('Yolculuk', '2,5 km / 18 dk'),
        ('Bisiklet ücreti', '0,00 ₺'),
      ],
    ),
    const SizedBox(height: 10),
    const Text(
      'Örnek: 4 km yolculuğun ilk 3 km’si kampanyadan karşılanır; kalan 1 km standart tarifeyle ücretlendirilir. Toplu ulaşım biniş ücreti kampanya kapsamında değildir.',
      style: TextStyle(fontSize: 12, height: 1.6),
    ),
    const SizedBox(height: 22),
    RilloBankCard(2, compact: true),
    const SizedBox(height: 14),
    FilledButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => QrCardsPage(state, initial: 2)),
      ),
      icon: const Icon(Icons.qr_code_2_rounded, size: 19),
      label: const Text('Dijital Kartımı aç'),
    ),
    campaignConditions(cityAnnouncements.first),
    campaignDemoNote,
  ]);
}

class _CampaignStep extends StatelessWidget {
  final String number, title, text;
  const _CampaignStep(this.number, this.title, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 35,
          height: 35,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rBeige,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            number,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        const SizedBox(width: 14),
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
              Text(text, style: const TextStyle(fontSize: 12, height: 1.6)),
            ],
          ),
        ),
      ],
    ),
  );
}

class CampaignDetailPage extends StatelessWidget {
  final RilloState state;
  final CityAnnouncement campaign;
  const CampaignDetailPage(this.state, this.campaign, {super.key});
  @override
  Widget build(BuildContext context) => DetailPage('Kampanyalar', [
    campaignHero(campaign),
    sectionLabel(
      'Nasıl yararlanırsın?',
      '1–30 Kasım 2026 · Dijital Kart sahiplerine özel',
    ),
    ...campaign.conditions
        .take(3)
        .toList()
        .asMap()
        .entries
        .map(
          (e) => _CampaignStep(
            '0${e.key + 1}',
            [
              'Kartını hazırla',
              'Koşulları tamamla',
              'Avantajını kullan',
            ][e.key],
            e.value,
          ),
        ),
    FilledButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => campaign == cityAnnouncements.last
              ? BalanceLoadPage(state, initialTarget: 2)
              : QrCardsPage(state, initial: 2),
        ),
      ),
      child: Text(
        campaign == cityAnnouncements.last
            ? 'Dijital Kartıma yükle'
            : 'Dijital Kartımı aç',
      ),
    ),
    campaignConditions(campaign),
    campaignDemoNote,
  ]);
}

class PersonalInformationPage extends StatefulWidget {
  final RilloState state;
  const PersonalInformationPage(this.state, {super.key});
  @override
  State<PersonalInformationPage> createState() =>
      _PersonalInformationPageState();
}

class _PersonalInformationPageState extends State<PersonalInformationPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.state.name);
  late final email = TextEditingController(text: widget.state.email);
  late final phone = TextEditingController(text: widget.state.phone);
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kişisel bilgilerim')),
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const Center(
              child: CircleAvatar(
                radius: 39,
                backgroundImage: AssetImage('assets/halil-avatar.png'),
              ),
            ),
            sectionLabel(
              'Seni tanıyalım.',
              'İletişim ve profil bilgilerini buradan yönet.',
            ),
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Ad soyad'),
              validator: (v) => v!.trim().split(RegExp(r'\s+')).length < 2
                  ? 'Adını ve soyadını gir.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: (v) =>
                  !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())
                  ? 'Geçerli bir e-posta gir.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Cep telefonu'),
              validator: (v) =>
                  v == widget.state.phone ||
                      RegExp(
                        r'^(?:\+90|0)?5\d{9}$',
                      ).hasMatch(v!.replaceAll(RegExp(r'[\s()-]'), ''))
                  ? null
                  : 'Geçerli bir cep telefonu gir.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                final s = widget.state;
                s.name = name.text.trim();
                s.email = email.text.trim();
                s.phone = phone.text.trim();
                s.changed();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bilgilerin bu cihazda kaydedildi.'),
                  ),
                );
                Navigator.pop(context);
              },
              child: const Text('Bilgileri Kaydet'),
            ),
            const DemoNote(
              'Değişiklikler yerel olarak saklanır. Telefon ve e-posta doğrulaması yapılmaz.',
            ),
          ],
        ),
      ),
    ),
  );
}

class PreferencesPage extends StatelessWidget {
  final RilloState s;
  const PreferencesPage(this.s, {super.key});
  Widget toggle(
    String key,
    String title,
    String subtitle, {
    bool enabled = true,
  }) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: const TextStyle(fontSize: 14)),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
    value: s.preferences[key]!,
    onChanged: enabled
        ? (v) {
            s.preferences[key] = v;
            s.changed();
          }
        : null,
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bildirim ve tercihler')),
    body: ListenableBuilder(
      listenable: s,
      builder: (c, _) => ListView(
        padding: const EdgeInsets.all(22),
        children: [
          sectionLabel(
            'Kontrol sende.',
            'Nelerden haberdar olmak istediğini seç.',
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Uygulama içi bildirimler'),
            value: s.notifications,
            onChanged: (v) {
              s.notifications = v;
              s.changed();
            },
          ),
          const Divider(),
          toggle(
            'lowBalance',
            'Düşük bakiye',
            'Kartın belirlediğin tutarın altına düştüğünde.',
            enabled: s.notifications,
          ),
          DropdownButtonFormField<int>(
            initialValue: s.lowBalanceLimit,
            decoration: const InputDecoration(labelText: 'Bakiye uyarı eşiği'),
            items: [2000, 5000, 10000, 20000]
                .map((v) => DropdownMenuItem(value: v, child: Text(tl(v))))
                .toList(),
            onChanged: (v) {
              if (v != null) {
                s.lowBalanceLimit = v;
                s.changed();
              }
            },
          ),
          toggle(
            'journeys',
            'Yolculuk ve işlemler',
            'Yükleme, aktarım ve kart durumu.',
            enabled: s.notifications,
          ),
          toggle(
            'disruptions',
            'Ulaşım duyuruları',
            'Hat ve iskele duyuruları.',
            enabled: s.notifications,
          ),
          toggle(
            'campaigns',
            'Kampanya ve etkinlikler',
            'Kent yaşamından haberler.',
            enabled: s.notifications,
          ),
          const Divider(),
          toggle(
            'email',
            'E-posta tercihimi kaydet',
            'İleride bağlanacak bildirim kanalı için tercih.',
          ),
          toggle('sms', 'SMS tercihimi kaydet', 'Bu prototip SMS göndermez.'),
          toggle(
            'quietHours',
            'Sessiz saatler',
            '22.00–08.00 arasında uygulama içi kampanyaları gizle.',
          ),
          const Divider(),
          toggle(
            'hideBalance',
            'Ana ekranda bakiyeyi gizle',
            'Hesap bakiyesi yerine noktalar göster.',
          ),
          toggle(
            'reduceMotion',
            'Hareketi azalt',
            'Fiş ve kart geçişlerindeki hareketi azalt.',
          ),
          const DemoNote(
            'Tercihler bu cihazda saklanır. Sistem, SMS veya e-posta bildirimi gönderilmez.',
          ),
        ],
      ),
    ),
  );
}

class SecurityPrivacyPage extends StatelessWidget {
  final RilloState s;
  final VoidCallback manageCards;
  const SecurityPrivacyPage(this.s, {required this.manageCards, super.key});
  @override
  Widget build(BuildContext context) => DetailPage('Güvenlik ve gizlilik', [
    sectionLabel(
      'Hesabın için net kontroller.',
      'Kartlarını yönet, bu cihazda saklanan verileri incele.',
    ),
    InfoTile(
      icon: Icons.lock_outline,
      title: 'Kart erişimini yönet',
      subtitle: 'Dondurma ve kullanıma açma · şifre + demo SMS',
      onTap: manageCards,
    ),
    const SizedBox(height: 14),
    const Text(
      'Bu cihaz',
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    info('Oturum', 'Şu anda kullandığın yerel demo oturumu'),
    info(
      'Biyometrik giriş',
      'Bu sürümde desteklenmiyor. Parmak izi veya yüz verisi toplanmaz.',
    ),
    info(
      'Şifre ve SMS',
      'Kart dondurma arayüzü test kodlarıyla çalışır. Gerçek kimlik doğrulama hizmeti bağlı değildir.',
    ),
    const Divider(),
    InfoTile(
      icon: Icons.visibility_off_outlined,
      title: 'Bakiye gizliliği',
      subtitle: 'Ana ekranda tutarı gizle',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => PreferencesPage(s)),
      ),
    ),
    InfoTile(
      icon: Icons.folder_open_outlined,
      title: 'Saklanan verilerim',
      subtitle: 'Profil, bakiyeler, kart durumları ve tercihler',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DetailPage('Bu cihazdaki veriler', [
            info('Profil', '${s.name}\n${s.email}\n${s.phone}'),
            ...List.generate(
              4,
              (i) => info(s.walletName(i - 1), tl(s.balanceOf(i - 1))),
            ),
            info(
              'Tercihler',
              s.preferences.entries
                  .map((e) => '${e.key}: ${e.value ? 'Açık' : 'Kapalı'}')
                  .join('\n'),
            ),
            const DemoNote(
              'Örnek yolculuklar uygulama tarafından üretilir. Gerçek konum veya seyahat takibi yapılmaz.',
            ),
          ]),
        ),
      ),
    ),
    info(
      'Saklama ve izinler',
      'Veriler uygulamanın yerel alanında tutulur. Kamera, konum ve kişiler izni kullanılmaz. Uygulama verilerini cihaz ayarlarından temizleyebilirsin.',
    ),
    info(
      'Üçüncü taraf paylaşımı',
      'Bu sürüm belediye, banka veya ödeme sistemlerine veri göndermez.',
    ),
  ]);
}

class CardManagementPage extends StatelessWidget {
  final RilloState s;
  final ValueChanged<int> onFreeze;
  const CardManagementPage(this.s, {required this.onFreeze, super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (c, _) => DetailPage('Kartlarım ve hesaplarım', [
      sectionLabel(
        'Cüzdanının yönetim merkezi.',
        'Bakiyeler, kart bilgileri ve kullanım tercihleri.',
      ),
      InfoTile(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Kocaeli hesabım',
        subtitle: 'Dijital hesap • 4023',
        trailing: tl(s.account),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => DetailPage('Hesap bilgileri', [
              info('Hesap sahibi', s.name),
              info('Hesap numarası', '•••• 4023'),
              info('Bakiye', tl(s.account)),
              info(
                'Kullanım',
                'Kartlarına bakiye aktarabilir veya demo yükleme yapabilirsin.',
              ),
              FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => BalanceTransferPage(s),
                  ),
                ),
                child: const Text('Bakiye aktar'),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 20),
      const Text(
        'Ulaşım kartlarım',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      ...List.generate(
        3,
        (i) => InfoTile(
          icon: Icons.credit_card_outlined,
          title: cardNames[i],
          subtitle:
              '${cardProviders[i]} · ${s.frozenCards[i] ? 'Dondurulmuş' : 'Kullanıma açık'}${s.favoriteCard == i ? ' · Varsayılan' : ''}',
          trailing: tl(s.balanceOf(i)),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ListenableBuilder(
                listenable: s,
                builder: (c, _) => DetailPage('Kart yönetimi', [
                  RilloBankCard(i, compact: true),
                  const SizedBox(height: 20),
                  info('Kart adı', cardNames[i]),
                  info('Kart numarası', cardNumber(i)),
                  info(
                    'Altyapı',
                    cardProviders[i] == 'KOBİL'
                        ? 'KOBİL · Kocaeli Bilişim (tasarım konsepti)'
                        : 'Kentkart (örnek kart)',
                  ),
                  info('Güncel bakiye', tl(s.balanceOf(i))),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: s.favoriteCard == i,
                    title: const Text('Varsayılan kartım'),
                    subtitle: const Text(
                      'QR ve yeni işlemlerde önce bu kart seçilir.',
                    ),
                    onChanged: s.favoriteCard == i
                        ? null
                        : (_) {
                            s.favoriteCard = i;
                            s.card = i;
                            s.changed();
                          },
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: s.frozenCards[i]
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BalanceLoadPage(s, initialTarget: i),
                            ),
                          ),
                    child: const Text('Bu karta bakiye ekle'),
                  ),
                  TextButton.icon(
                    onPressed: () => onFreeze(i),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(
                      s.frozenCards[i] ? 'Kartı Kullanıma Aç' : 'Kartı Dondur',
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
      const DemoNote(
        'Kentkart ve KOBİL altyapı ayrımı görsel bir konsepttir. Gerçek kart sorgulaması yapılmaz.',
      ),
    ]),
  );
}

class HelpCenterPage extends StatefulWidget {
  const HelpCenterPage({super.key});
  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  String query = '';
  static const questions = [
    (
      'Bakiye yükleme nasıl yapılır?',
      'Anasayfa → Bakiye Ekle. Hesap veya kart seç, 1–2.000 TL arasında bir tutar gir. Devam Et ile özeti incele ve demo yüklemeyi onayla. İşlem fişi açılır. Gerçek ödeme alınmaz.',
    ),
    (
      'Bakiye neden aktarılamıyor?',
      'Kaynak ve hedef farklı olmalı, kaynakta yeterli bakiye bulunmalı. Dondurulmuş kartlara veya kartlardan aktarım yapılamaz. Onaydan önce işlem özetini kontrol et.',
    ),
    (
      'QR kart nasıl kullanılır?',
      'Alt bardaki QR düğmesine dokun, kartını seç. Kod 60 saniye geçerlidir. Bu demodaki kodlar gerçek araçlarda geçerli değildir.',
    ),
    (
      'Kartım kayboldu, ne yapabilirim?',
      'Profil → Kartlarım ve hesaplarım → Kart yönetimi üzerinden Kartı Dondur seç. Demo şifresi ve SMS koduyla arayüzü deneyebilirsin. Gerçek bir kayıp için kart sağlayıcının resmî kanallarına başvur.',
    ),
    (
      'İşlem fişini nerede görürüm?',
      'Yükleme veya aktarım tamamlanınca fiş otomatik açılır. Aynı oturumdaki kayıtlar Anasayfa → Son hareketler → Tümü bölümünde görünür.',
    ),
    (
      'İstatistikteki araçlar neyi ifade ediyor?',
      'Otobüs, tramvay ve vapur simgeleri kayıttaki hat türüne göre gösterilir. Dönem ve kart filtresi binişleri ve harcamaları birlikte günceller.',
    ),
    (
      'Bildirimler neden telefonuma gelmiyor?',
      'Bu sürüm yalnızca uygulama içi bildirimleri ve tercihlerini gösterir. Sistem, SMS ve e-posta hizmetleri bağlı değildir.',
    ),
    (
      'Verilerim nerede saklanıyor?',
      'Profil bilgileri, bakiyeler ve tercihler cihazda saklanır. Yolculuklar örnek verilerdir. Canlı ulaşım veya banka bağlantısı bulunmaz.',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final result = questions.where(
      (q) => '${q.$1} ${q.$2}'.toLowerCase().contains(query.toLowerCase()),
    );
    return DetailPage('Yardım merkezi', [
      sectionLabel(
        'Nasıl yardımcı olabiliriz?',
        'İşlemler, kartlar ve hesabın için kısa yanıtlar.',
      ),
      TextField(
        onChanged: (v) => setState(() => query = v),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Yardım konularında ara',
        ),
      ),
      const SizedBox(height: 20),
      ...result.map(
        (q) => ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            q.$1,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                q.$2,
                style: const TextStyle(fontSize: 13, height: 1.6),
              ),
            ),
          ],
        ),
      ),
      if (result.isEmpty)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Bu arama için konu bulunamadı. “Bakiye” veya “kart” deneyebilirsin.',
          ),
        ),
      const SizedBox(height: 20),
      info(
        'Canlı destek',
        'Bu prototip destek talebi göndermez. Gerçek kart işlemleri için resmî kart sağlayıcısının yardım kanalını kullan.',
      ),
    ]);
  }
}

class AboutTransportPage extends StatelessWidget {
  const AboutTransportPage({super.key});
  @override
  Widget build(BuildContext context) => DetailPage('Uygulama hakkında', [
    const SizedBox(height: 15),
    const Center(child: KocaeliWordmark(size: 52)),
    sectionLabel(
      'Şehir cebinde.',
      'Ulaşım kartların, hesabın ve kent yaşamı bir arada.',
    ),
    info('Sürüm', '1.1.0 · tasarım prototipi'),
    info(
      'Neler yapabilirsin?',
      'Kartlarını yönet, demo bakiye yükle ve aktar, QR ekranını aç, yolculuk dağılımını incele ve kent duyurularını keşfet.',
    ),
    const Divider(),
    const SizedBox(height: 12),
    const ProviderMark('KOBİL'),
    info(
      'Kocaeli Bilişim',
      'Belediyenin dijital ulaşım altyapısı için önerilen isim ve minimal K logosu. KOBİL gerçek bir şirket veya entegrasyon iddiası değildir.',
    ),
    info(
      'Kart altyapıları',
      'Kentkart ve KOBİL etiketleri örnek kartların altyapı ayrımını anlatır. Gerçek sağlayıcı bağlantısı bulunmaz.',
    ),
    info(
      'Veri ve gizlilik',
      'Tercihler ve bakiyeler bu cihazda saklanır. Uygulama canlı konum takibi yapmaz; gerçek banka kartı bilgisi istemez.',
    ),
    info(
      'Tasarım ve lisanslar',
      'Görsel başlangıç referansı: Fieon Art / Rixlab Agency — Rillo Branding. Kocaeli kart yazısı ve KOBİL işareti bu prototipe özeldir. Yazı ailesi: Manrope (OFL).',
    ),
    TextButton(
      onPressed: () => showLicensePage(
        context: context,
        applicationName: 'Kocaeli Ulaşım Cüzdanı',
        applicationVersion: '1.1.0',
      ),
      child: const Text('Açık kaynak lisansları'),
    ),
    const DemoNote(
      'Resmî belediye uygulaması değildir. Gerçek ödeme, seyahat hakkı veya indirim sağlamaz.',
    ),
  ]);
}
