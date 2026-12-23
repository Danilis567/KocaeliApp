import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rillo/rillo_app.dart';
import 'package:rillo/transport_ui.dart';

RilloState testState([SharedPreferences? prefs]) =>
    RilloState(prefs, KobisFeed(demo: true));

void main() {
  testWidgets('Capture Rillo screens', (t) async {
    await (FontLoader(
      'RilloSans',
    )..addFont(rootBundle.load('assets/manrope.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('Wallet')
          ..addFont(rootBundle.load('assets/roboto-regular.ttf'))
          ..addFont(rootBundle.load('assets/roboto-bold.ttf')))
        .load();
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    for (final tab in [0, 1, 2, 3]) {
      t.view.physicalSize = const Size(390, 900);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: RilloApp(testState(), initialTab: tab, key: ValueKey(tab)),
        ),
      );
      await t.runAsync(() async {
        await precacheImage(
          const AssetImage('assets/halil-avatar.png'),
          key.currentContext!,
        );
      });
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'docs/screenshots/rillo-${['home', 'bike', 'wallet', 'profile'][tab]}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    for (final extra in ['more', 'freeze']) {
      t.view.physicalSize = const Size(390, 900);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: RilloApp(
            testState(),
            initialTab: extra == 'freeze' ? 2 : 0,
            key: ValueKey(extra),
          ),
        ),
      );
      await t.pumpAndSettle();
      final target = find.text(extra == 'freeze' ? 'Kartı Dondur' : 'Diğer');
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'docs/screenshots/rillo-$extra.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    for (final name in [
      'transfer',
      'load',
      'personal',
      'preferences',
      'manage',
      'help',
      'about',
      'bike',
      'campaign',
      'statistics',
      'kobis-station',
      'kobis-scan',
      'kobis-rental',
      'kobis-active',
    ]) {
      t.view.physicalSize = const Size(390, 900);
      final key = GlobalKey();
      final state = testState();
      if (name == 'kobis-active')
        state.startBikeDemo('KBS-041', kobisStations.first.name);
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: RilloApp(state, key: ValueKey(name)),
        ),
      );
      await t.pumpAndSettle();
      final page = switch (name) {
        'transfer' => BalanceTransferPage(state),
        'load' => BalanceLoadPage(state, initialTarget: 2),
        'personal' => PersonalInformationPage(state),
        'preferences' => PreferencesPage(state),
        'manage' => CardManagementPage(state, onFreeze: (_) {}),
        'help' => const HelpCenterPage(),
        'bike' => BikeCampaignPage(state),
        'campaign' => CampaignDetailPage(state, cityAnnouncements.last),
        'statistics' => StatisticsPage(state),
        'kobis-station' => KobisStationPage(state, kobisStations.first),
        'kobis-scan' => KobisScanPage(state, kobisStations.first),
        'kobis-rental' => KobisRentalPage(
          state,
          kobisStations.first,
          'KBS-041',
        ),
        'kobis-active' => KobisActiveRidePage(state),
        _ => const AboutTransportPage(),
      };
      Navigator.of(
        t.element(find.byType(TransportShell)),
      ).push(MaterialPageRoute<void>(builder: (_) => page));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'docs/screenshots/kocaeli-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    t.view.physicalSize = const Size(512, 512);
    final iconKey = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: iconKey,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: rLime,
            child: Center(
              child: Text(
                'K',
                style: TextStyle(
                  color: rGreen,
                  fontFamily: 'RilloSans',
                  fontWeight: FontWeight.w900,
                  fontSize: 330,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final boundary =
          iconKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final targets = <String, int>{
        'web/favicon.png': 64,
        'web/icons/Icon-192.png': 192,
        'web/icons/Icon-512.png': 512,
        'web/icons/Icon-maskable-192.png': 192,
        'web/icons/Icon-maskable-512.png': 512,
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
        'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
        'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
      };
      for (final entry in targets.entries) {
        final image = await boundary.toImage(pixelRatio: entry.value / 512);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(entry.key).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      }
    });
  });
}
