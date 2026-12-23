import 'package:flutter/material.dart';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rillo/rillo_app.dart';
import 'package:rillo/transport_ui.dart';
import 'package:rillo/kobis_camera.dart';

RilloState testState([SharedPreferences? prefs]) =>
    RilloState(prefs, KobisFeed(demo: true));

void main() {
  testWidgets(
    'Any decoded QR opens one review and scanning resumes on return',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final state = testState();
      await t.pumpWidget(RilloApp(state));
      final navigator = t.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => KobisScanPage(state, kobisStations.first),
        ),
      );
      await t.pumpAndSettle();
      final camera = t.widget<KobisCameraView>(find.byType(KobisCameraView));
      camera.onRead('https://example.com/not-a-bike-qr');
      camera.onRead('second-qr');
      await t.pumpAndSettle();
      expect(find.byType(KobisRentalPage), findsOneWidget);
      expect(
        t.widget<KobisRentalPage>(find.byType(KobisRentalPage)).bike,
        '12135656',
      );
      expect(state.bikeRide, isNull);
      navigator.pop();
      await t.pumpAndSettle();
      expect(find.byType(KobisCameraView), findsOneWidget);
      t
          .widget<KobisCameraView>(find.byType(KobisCameraView))
          .onRead('another arbitrary QR');
      await t.pumpAndSettle();
      expect(find.byType(KobisRentalPage), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Bike manual entry expands, validates, and opens review', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final state = testState();
    await t.pumpWidget(RilloApp(state));
    t
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => KobisScanPage(state, kobisStations.first),
          ),
        );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bike-code')), findsNothing);
    await t.ensureVisible(find.text('Kodu elle gir'));
    await t.tap(find.text('Kodu elle gir'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('bike-code')), 'wrong');
    await t.ensureVisible(find.text('Bisikleti kontrol et'));
    await t.tap(find.text('Bisikleti kontrol et'));
    await t.pumpAndSettle();
    expect(
      find.text('8 haneli bisiklet kodunu gir. Örnek: 12135656.'),
      findsOneWidget,
    );
    await t.enterText(find.byKey(const ValueKey('bike-code')), '12135656');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('Kiralama özeti'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Kobis map expands and returns with selected station', (t) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(RilloApp(testState(), initialTab: 1));
    await t.tap(find.byTooltip('Haritayı büyüt'));
    await t.pumpAndSettle();
    expect(find.text('KOBİS haritası'), findsOneWidget);
    await t.tap(find.byTooltip('İzmit Marina'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Haritayı küçült'));
    await t.pumpAndSettle();
    expect(find.text('KOBİS haritası'), findsNothing);
    expect(find.text('İzmit Marina'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  test('Bike demo rejects concurrent rides and frozen digital cards', () {
    final state = testState();
    state.frozenCards[2] = true;
    expect(state.startBikeDemo('KBS-041', 'SEKA Park'), isNotNull);
    expect(state.bikeRide, isNull);
    state.frozenCards[2] = false;
    expect(state.startBikeDemo('KBS-041', 'SEKA Park'), isNull);
    expect(state.startBikeDemo('KBS-042', 'İzmit Marina'), isNotNull);
    state.finishBikeDemo('İzmit Marina');
    expect(state.bikeRide, isNull);
    expect(state.bikeHistory.single.returnStation, 'İzmit Marina');
  });
  testWidgets('Kobis demo rental and return preserve wallet balances', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final state = testState();
    final balances = List<int>.from(state.balances);
    await t.pumpWidget(RilloApp(state, initialTab: 1));
    await t.tap(find.text('Bisiklet tara'));
    await t.pumpAndSettle();
    t
        .widget<KobisCameraView>(find.byType(KobisCameraView))
        .onRead('https://example.com/any-qr');
    await t.pumpAndSettle();
    expect(find.text('Kiralama özeti'), findsOneWidget);
    expect(state.bikeRide, isNull);
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.text('Demo sürüşünü başlat'));
    await t.pumpAndSettle();
    expect(state.bikeRide?.bike, '12135656');
    expect(find.byType(KobisActiveRidePage), findsOneWidget);
    await t.tap(find.text('Demo iadeyi doğrula'));
    await t.pumpAndSettle();
    expect(state.bikeRide, isNull);
    expect(state.bikeHistory.length, 1);
    expect(state.balances, balances);
    expect(find.text('İyi ki pedalladın.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Empty bike station cannot start rental', (t) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(RilloApp(testState(), initialTab: 1));
    await t.tap(find.byTooltip('Yahya Kaptan'));
    await t.pumpAndSettle();
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Bu istasyonda bisiklet yok'),
          )
          .onPressed,
      isNull,
    );

    expect(find.text('12'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Campaign carousel supports mouse drag, arrows and direct selection',
    (t) async {
      t.view.physicalSize = const Size(390, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(RilloApp(testState()));
      final carousel = find.byKey(const PageStorageKey('city-announcements'));
      await t.drag(
        carousel,
        const Offset(-350, 0),
        kind: PointerDeviceKind.mouse,
      );
      await t.pumpAndSettle();
      expect(find.text('Şehrin ritmine katıl.').hitTestable(), findsOneWidget);
      await t.tap(find.byTooltip('Sonraki kampanya'));
      await t.pumpAndSettle();
      expect(
        find.text('İskeleye uzanan bir yol.').hitTestable(),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('4. kampanya'));
      await t.pumpAndSettle();
      expect(
        find.text('İlk yüklemene küçük bir merhaba.').hitTestable(),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Bike campaign explains transfer and opens digital card', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final state = testState();
    expect(state.card, 2);
    expect(cardNames[2], 'Dijital Kart');
    await t.pumpWidget(RilloApp(state));
    await t.tap(find.text('Yolun bisikletle devam etsin.'));
    await t.pumpAndSettle();
    expect(find.byType(BikeCampaignPage), findsOneWidget);
    expect(find.text('60 dakika içinde bisiklete geç'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Dijital Kartımı aç'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(find.text('Dijital Kartımı aç'));
    await t.pumpAndSettle();
    expect(t.widget<QrCardsPage>(find.byType(QrCardsPage)).initial, 2);
  });
  testWidgets('Profile opens dedicated management and personal pages', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(RilloApp(testState(), initialTab: 3));
    await t.tap(find.text('Kişisel bilgilerim'));
    await t.pumpAndSettle();
    expect(find.byType(PersonalInformationPage), findsOneWidget);
    Navigator.of(t.element(find.byType(PersonalInformationPage))).pop();
    await t.pumpAndSettle();
    await t.tap(find.text('Kartlarım ve hesaplarım'));
    await t.pumpAndSettle();
    expect(find.byType(CardManagementPage), findsOneWidget);
    await t.tap(find.text('Öğrenci Kartı'));
    await t.pumpAndSettle();
    expect(find.text('Kart yönetimi'), findsOneWidget);
    expect(
      find.text('KOBİL · Kocaeli Bilişim (tasarım konsepti)'),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });
  testWidgets('Settings affect visible balance and notification categories', (
    t,
  ) async {
    final state = testState();
    state.preferences['hideBalance'] = true;
    await t.pumpWidget(RilloApp(state));
    expect(find.text('•••• ₺'), findsOneWidget);
    await t.tap(find.byTooltip('Bildirimler'));
    await t.pumpAndSettle();
    expect(find.text('Ulaşım duyuruları'), findsOneWidget);
    state.notifications = false;
    state.changed();
    await t.pumpAndSettle();
    expect(find.text('Yeni bildirimin yok'), findsOneWidget);
    expect(find.text('Ulaşım duyuruları'), findsNothing);
  });
  testWidgets('Dedicated service pages fit narrow screens', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final state = testState();
    for (final page in [
      BalanceTransferPage(state),
      BalanceLoadPage(state, initialTarget: 1),
      PersonalInformationPage(state),
      PreferencesPage(state),
      SecurityPrivacyPage(state, manageCards: () {}),
      const HelpCenterPage(),
      const AboutTransportPage(),
      BikeCampaignPage(state),
      CampaignDetailPage(state, cityAnnouncements.last),
    ]) {
      await t.pumpWidget(RilloApp(state, key: UniqueKey()));
      Navigator.of(
        t.element(find.byType(TransportShell)),
      ).push(MaterialPageRoute<void>(builder: (_) => page));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView).last, const Offset(0, -500));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
  test('Route mode maps bus, tram and ferry consistently', () {
    expect(modeForLine('200 • İzmit – Gebze'), TransitMode.bus);
    expect(modeForLine('Akçaray • Otogar – Plajyolu'), TransitMode.tram);
    expect(modeForLine('Vapur • İzmit – Gölcük'), TransitMode.ferry);
    expect(transitIcon('Akçaray'), Icons.tram_rounded);
    expect(transitIcon('Vapur'), Icons.directions_boat_rounded);
    expect(
      testState().rides.map((r) => r.mode).toSet(),
      TransitMode.values.toSet(),
    );
  });
  test('Profile and granular preferences survive reload', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = testState(prefs)
      ..name = 'Halil Anık'
      ..favoriteCard = 2;
    state.preferences['hideBalance'] = true;
    state.preferences['campaigns'] = true;
    state.changed();
    final restored = testState(prefs);
    expect(restored.preferences['hideBalance'], true);
    expect(restored.preferences['campaigns'], true);
    expect(restored.card, 2);
  });
  testWidgets('Loading has a review and consent gate before mutation', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final state = testState();
    await t.pumpWidget(RilloApp(state));
    await t.tap(find.text('Bakiye Ekle'));
    await t.pumpAndSettle();
    expect(find.byType(BalanceLoadPage), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('load-amount')), '100');
    await t.ensureVisible(find.text('Devam Et'));
    await t.tap(find.text('Devam Et'));
    await t.pumpAndSettle();
    expect(find.text('Yükleme özeti'), findsOneWidget);
    expect(state.account, 114000);
    final confirm = find.widgetWithText(FilledButton, 'Yüklemeyi Onayla');
    expect(t.widget<FilledButton>(confirm).onPressed, isNull);
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(confirm);
    await t.pumpAndSettle();
    expect(state.account, 124000);
    expect(find.byType(TransactionReceiptPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Announcements swipe and open news rather than statistics', (
    t,
  ) async {
    await t.pumpWidget(RilloApp(testState()));
    await t.drag(
      find.byKey(const PageStorageKey('city-announcements')),
      const Offset(-350, 0),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Şehrin ritmine katıl.'));
    await t.pumpAndSettle();
    expect(find.text('Kampanyalar'), findsOneWidget);
    expect(find.text('Seyahat özeti'), findsNothing);
    expect(t.takeException(), isNull);
  });
  test('Five greetings change at defined hour boundaries', () {
    expect(greeting(DateTime(2026, 1, 1, 0)), 'Geceye merhaba!');
    expect(greeting(DateTime(2026, 1, 1, 5)), 'Günaydın!');
    expect(greeting(DateTime(2026, 1, 1, 11)), 'İyi günler!');
    expect(greeting(DateTime(2026, 1, 1, 17)), 'İyi akşamlar!');
    expect(greeting(DateTime(2026, 1, 1, 21)), 'İyi geceler!');
  });
  test('Transfers preserve total and reject invalid or frozen wallets', () {
    final s = testState(), total = testState().total;
    expect(s.transfer(-1, 0, 5000), isNull);
    expect(s.total, total);
    expect(s.account, 109000);
    expect(s.balanceOf(0), 29550);
    final before = List<int>.from(s.balances);
    expect(s.transfer(0, 0, 100), isNotNull);
    expect(s.transfer(0, 1, 9999999), isNotNull);
    expect(s.transfer(0, 1, -100), isNotNull);
    expect(s.balances, before);
    s.frozenCards[0] = true;
    expect(s.transfer(-1, 0, 100), isNotNull);
    expect(s.transfer(0, -1, 100), isNotNull);
    expect(s.load(0, 1000), isNotNull);
  });
  test('Freeze requires password and SMS and affects only target card', () {
    final s = testState();
    expect(s.verifyFreeze(1, 'bad', '654321'), isNotNull);
    expect(s.verifyFreeze(1, '123456', 'bad'), isNotNull);
    expect(s.frozenCards, [false, false, false]);
    expect(s.verifyFreeze(1, '123456', '654321'), isNull);
    expect(s.frozenCards, [false, true, false]);
    expect(s.verifyFreeze(1, '123456', '654321'), isNull);
    expect(s.frozenCards, [false, false, false]);
  });
  test('Scope filters trip data and currency parses Turkish decimals', () {
    final s = testState();
    expect(s.scope, -1);
    final all = s.scopedRides.length;
    s.scope = 1;
    expect(s.scopedRides.every((r) => r.card == 1), true);
    expect(s.scopedRides.length, lessThan(all));
    expect(tl(1250080), '12.500,80 ₺');
    expect(parseCents('100,25'), 10025);
    for (final raw in ['NaN', '-1', '1,234', 'abc', '0']) {
      expect(parseCents(raw), isNull);
    }
  });
  test('Balances and card states survive local reload', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = testState(prefs);
    s.transfer(-1, 2, 2000);
    s.verifyFreeze(2, '123456', '654321');
    final restored = testState(prefs);
    expect(restored.balances, s.balances);
    expect(restored.frozenCards, s.frozenCards);
    expect(restored.name, 'Halil Anık');
  });
  for (final width in [360.0, 390.0, 430.0]) {
    testWidgets('Turkish screens fit $width', (t) async {
      t.view.physicalSize = Size(width, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(RilloApp(testState()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Halil Anık'), findsOneWidget);
      expect(find.text('Hesap Bakiyesi'), findsOneWidget);
      expect(find.byTooltip('Add money'), findsNothing);
      for (final name in ['Bisiklet', 'Cüzdan', 'Profil', 'Anasayfa']) {
        await t.tap(find.byTooltip(name));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }
  testWidgets(
    'Freeze wizard does not change card before both verification steps',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = testState();
      await t.pumpWidget(RilloApp(s, initialTab: 2));
      await t.ensureVisible(find.text('Kartı Dondur'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kartı Dondur'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('freeze-password')), 'wrong');
      await t.tap(find.text('Devam Et'));
      await t.pumpAndSettle();
      expect(s.frozen, false);
      expect(find.text('Şifre hatalı.'), findsOneWidget);
      await t.enterText(
        find.byKey(const ValueKey('freeze-password')),
        '123456',
      );
      await t.tap(find.text('Devam Et'));
      await t.pumpAndSettle();
      expect(s.frozen, false);
      await t.enterText(find.byKey(const ValueKey('freeze-sms')), '111111');
      await t.tap(find.text('İşlemi Doğrula'));
      await t.pumpAndSettle();
      expect(s.frozen, false);
      await t.enterText(find.byKey(const ValueKey('freeze-sms')), '654321');
      await t.tap(find.text('İşlemi Doğrula'));
      await t.pumpAndSettle();
      expect(s.frozen, true);
      expect(find.text('Kart donduruldu'), findsOneWidget);
    },
  );
  testWidgets(
    'More menu exposes QR cards and transfer form updates both balances',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = testState()..card = 0;
      await t.pumpWidget(RilloApp(s));
      await t.tap(find.text('Diğer'));
      await t.pumpAndSettle();
      expect(find.text('QR Kartlar'), findsOneWidget);
      await t.tap(find.text('Bakiye Aktarımı'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('transfer-amount')), '50');
      await t.ensureVisible(find.text('Aktarımı Onayla'));
      await t.tap(find.text('Aktarımı Onayla'));
      await t.pumpAndSettle();
      expect(s.account, 114000);
      await t.tap(find.text('Aktarımı Tamamla'));
      await t.pumpAndSettle();
      expect(s.account, 109000);
      expect(s.balanceOf(0), 29550);
    },
  );
  testWidgets('Statistics defaults to total and swiping changes card scope', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = testState();
    await t.pumpWidget(RilloApp(s, initialTab: 3));
    await t.tap(find.text('İstatistik'));
    await t.pumpAndSettle();
    expect(s.scope, -1);
    await t.drag(
      find.byKey(const PageStorageKey('scope-picker')),
      const Offset(-310, 0),
    );
    await t.pumpAndSettle();
    expect(s.scope, 0);
    await t.scrollUntilVisible(
      find.text('Aylık').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('Aylık').first);
    await t.pumpAndSettle();
    expect(find.text('Günlük biniş sayısı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Center QR shortcut opens the selected card', (t) async {
    final state = testState()..card = 1;
    await t.pumpWidget(RilloApp(state));
    final bar = t.getRect(find.byKey(const ValueKey('bottom-bar')));
    final qr = t.getRect(find.byKey(const ValueKey('bottom-qr')));
    expect(qr.center.dx, closeTo(bar.center.dx, .1));
    expect(qr.center.dy, closeTo(bar.center.dy, .1));
    expect(qr.width, 60);
    expect(qr.height, 60);
    await t.tap(find.byTooltip('QR hızlı erişim'));
    await t.pumpAndSettle();
    expect(find.text('QR Kartlar'), findsOneWidget);
    final page = t.widget<QrCardsPage>(find.byType(QrCardsPage));
    expect(page.initial, 1);
    await t.pumpWidget(const SizedBox());
  });
}
