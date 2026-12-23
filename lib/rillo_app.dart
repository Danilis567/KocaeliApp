import 'package:flutter_localizations/flutter_localizations.dart';
import 'transport_data.dart';
import 'transport_ui.dart';
export 'transport_data.dart';

import 'package:flutter/material.dart';

const rGreen = Color(0xFF122D00),
    rLime = Color(0xFFB5E000),
    rBeige = Color(0xFFECF0D0),
    rBlue = Color(0xFF7BC6F2),
    rGold = Color(0xFFFADD56),
    rGrey = Color(0xFFF3F4F0);

class RilloApp extends StatelessWidget {
  final RilloState state;
  final int initialTab;
  const RilloApp(this.state, {this.initialTab = 0, super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kocaeli — Ulaşım Cüzdanı',
    debugShowCheckedModeBanner: false,
    locale: const Locale('tr'),
    supportedLocales: const [Locale('tr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'RilloSans',
      scaffoldBackgroundColor: Colors.white,
      colorScheme: ColorScheme.fromSeed(seedColor: rGreen).copyWith(
        primary: rGreen,
        secondary: rLime,
        surface: Colors.white,
        onSurface: rGreen,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: rGreen,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: rGrey,
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: rGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 50),
          shape: const StadiumBorder(),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E6DA),
        thickness: 1,
      ),
    ),
    builder: (c, child) => ColoredBox(
      color: const Color(0xFFF1F3EB),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations:
                    MediaQuery.disableAnimationsOf(context) ||
                    state.preferences['reduceMotion']!,
              ),
              child: child!,
            ),
          ),
        ),
      ),
    ),
    home: TransportShell(state, initialTab: initialTab),
  );
}

class KocaeliWordmark extends StatelessWidget {
  final double size;
  final Color color;
  const KocaeliWordmark({this.size = 48, this.color = rGreen, super.key});
  @override
  Widget build(BuildContext context) => Text(
    'Kocaeli',
    maxLines: 1,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: FontWeight.w900,
      letterSpacing: -size * .065,
      height: 1,
    ),
  );
}

class ProviderMark extends StatelessWidget {
  final String provider;
  final Color color;
  const ProviderMark(this.provider, {this.color = rGreen, super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (provider == 'KOBİL') ...[
        SizedBox(
          width: 19,
          height: 21,
          child: CustomPaint(painter: _KobilMark(color)),
        ),
        const SizedBox(width: 5),
      ],
      Text(
        provider == 'Kentkart' ? 'kentkart' : 'KOBİL',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
        ),
      ),
    ],
  );
}

class _KobilMark extends CustomPainter {
  final Color color;
  const _KobilMark(this.color);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 20, s.height / 22);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawLine(const Offset(3, 3), const Offset(3, 19), p);
    c.drawPath(
      Path()
        ..moveTo(16, 3)
        ..lineTo(8, 11)
        ..lineTo(16, 19),
      p,
    );
    c.drawCircle(const Offset(3, 11), 1.7, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_KobilMark old) => old.color != color;
}

class RilloBankCard extends StatelessWidget {
  final int type;
  final bool compact;
  const RilloBankCard(this.type, {this.compact = false, super.key});
  @override
  Widget build(BuildContext c) {
    final bg = [rLime, rBeige, rGreen][type], fg = type == 2 ? rBeige : rGreen;
    return AspectRatio(
      aspectRatio: 1.62,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: LayoutBuilder(
          builder: (c, box) => Stack(
            children: [
              if (type == 2)
                Positioned.fill(
                  child: CustomPaint(painter: _DigitalCardCoating(rLime)),
                ),
              if (type != 2)
                Positioned(
                  right: -26,
                  bottom: -44,
                  child: Container(
                    width: box.maxWidth * .65,
                    height: box.maxWidth * .65,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: fg.withValues(alpha: .07),
                        width: 24,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.all(compact ? 15 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cardNames[type],
                            style: TextStyle(color: fg, fontSize: 11),
                          ),
                        ),
                        ProviderMark(cardProviders[type], color: fg),
                      ],
                    ),
                    const Spacer(),
                    FittedBox(
                      child: KocaeliWordmark(
                        size: compact ? 43 : 58,
                        color: fg,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(
                          type == 2
                              ? 'DİJİTAL · QR İLE GEÇ'
                              : 'ULAŞIMIN YANINDA',
                          style: TextStyle(
                            color: fg,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          type == 2
                              ? Icons.qr_code_2_rounded
                              : Icons.waves_rounded,
                          color: fg,
                          size: 19,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DigitalCardCoating extends CustomPainter {
  final Color color;
  const _DigitalCardCoating(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color.withValues(alpha: .15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final x = size.width * .64;
    for (var i = 0; i < 6; i++) {
      final path = Path()
        ..moveTo(x + i * 15, -10)
        ..lineTo(x + i * 15, size.height * .30)
        ..lineTo(x - 35 + i * 15, size.height * .53)
        ..lineTo(x - 35 + i * 15, size.height + 10);
      canvas.drawPath(path, pen);
      canvas.drawCircle(
        Offset(x - 35 + i * 15, size.height * .72),
        3.5,
        Paint()..color = color.withValues(alpha: .24),
      );
    }
    final dots = Paint()..color = color.withValues(alpha: .16);
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 6; col++) {
        canvas.drawCircle(
          Offset(size.width * .83 + col * 9, size.height * .51 + row * 9),
          1.3,
          dots,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DigitalCardCoating old) => old.color != color;
}

class RilloCardStack extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  const RilloCardStack({
    required this.selected,
    required this.onSelected,
    super.key,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const step = 56.0;
      final order = [0, 1, 2]..remove(selected);
      order.add(selected);
      return SizedBox(
        height: box.maxWidth / 1.62 + step * 2,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final type in order)
              AnimatedPositioned(
                key: ValueKey(type),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 420),
                curve: Curves.easeInOutCubic,
                top: order.indexOf(type) * step,
                left: 0,
                right: 0,
                child: Semantics(
                  selected: type == selected,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(type),
                      child: RilloBankCard(type),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
