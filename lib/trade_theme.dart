import 'package:flutter/material.dart';

/// Schriften des Kontorbuchs: Almendra für Titel, Almendra SC für Rubriken,
/// Crimson Pro mit tabellarischen Ziffern für Text und Beträge.
const titleFont = 'Almendra';
const rubricFont = 'Almendra SC';
const bodyFont = 'Crimson Pro';
const initialFont = 'UnifrakturMaguntia';
const _figures = [FontFeature.tabularFigures(), FontFeature.liningFigures()];

const _parchment = AssetImage('assets/pergament.jpg');
const _leather = AssetImage('assets/leder.png');

/// Semantische Farbrollen beider Themes (Designsystem §4.2).
@immutable
class PhexTokens extends ThemeExtension<PhexTokens> {
  const PhexTokens({
    required this.dark,
    required this.ink,
    required this.muted,
    required this.rubric,
    required this.rule,
    required this.softRule,
    required this.teal,
    required this.selection,
    required this.field,
    required this.tabIdle,
    required this.tabActive,
    required this.page,
    required this.gold,
  });

  final bool dark;

  /// Primärtext (Tinte bzw. Elfenbein).
  final Color ink;

  /// Sekundärtext.
  final Color muted;

  /// Rubrikfarbe für Kapitel und Spaltenköpfe (Rötel bzw. Messing).
  final Color rubric;
  final Color rule;
  final Color softRule;

  /// Phex-Türkis als lesbare Textfarbe für positive Zustände.
  final Color teal;
  final Color selection;
  final Color field;
  final Color tabIdle;
  final Color tabActive;
  final Color page;
  final Color gold;

  static const tealSeal = Color(0xff2e6e66);
  static const amberSeal = Color(0xffc08a2c);
  static const redSeal = Color(0xff8e3526);
  static const sootSeal = Color(0xff3b2a22);
  static const bookmark = Color(0xff8a3324);
  static const leatherInk = Color(0xffe9c987);
  static const leatherText = Color(0xffd8c29a);
  static const brassLight = Color(0xffeed49a);
  static const brass = Color(0xffc39a55);
  static const brassDark = Color(0xff7c5a2b);
  static const warnFill = Color(0x52d6962d);
  static const warnInk = Color(0xff4e2f08);
  static const warnDarkInk = Color(0xfff0c987);

  static const light = PhexTokens(
    dark: false,
    ink: Color(0xff2b1d12),
    muted: Color(0xff57422e),
    rubric: Color(0xff7e2f22),
    rule: Color(0x8c4a2f18),
    softRule: Color(0x474a2f18),
    teal: Color(0xff1b5b56),
    selection: Color(0x1f7e2f22),
    field: Color(0x61fff8e4),
    tabIdle: Color(0x38785428),
    tabActive: Color(0x8cfff8e4),
    page: Color(0xffebd8ac),
    gold: Color(0xff8a6428),
  );

  static const darkTokens = PhexTokens(
    dark: true,
    ink: Color(0xffeadcc0),
    muted: Color(0xffc9b594),
    rubric: Color(0xffd9b36c),
    rule: Color(0x8cd9b36c),
    softRule: Color(0x3dd9b36c),
    teal: Color(0xff6cc2ba),
    selection: Color(0x26d9b36c),
    field: Color(0x40000000),
    tabIdle: Color(0x47000000),
    tabActive: Color(0x29d9b36c),
    page: Color(0xff2a1e16),
    gold: Color(0xffd9b36c),
  );

  static PhexTokens of(BuildContext context) =>
      Theme.of(context).extension<PhexTokens>() ?? light;

  @override
  PhexTokens copyWith() => this;

  @override
  PhexTokens lerp(PhexTokens? other, double t) =>
      other == null || t < .5 ? this : other;
}

TextStyle rubricStyle(BuildContext context, {double size = 16}) => TextStyle(
  fontFamily: rubricFont,
  fontSize: size,
  letterSpacing: 1,
  color: PhexTokens.of(context).rubric,
);

TextStyle titleStyle(BuildContext context, double size, {Color? color}) =>
    TextStyle(
      fontFamily: titleFont,
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.1,
      color: color ?? PhexTokens.of(context).ink,
    );

/// Ledereinband hinter der gesamten App.
class LeatherBackdrop extends StatelessWidget {
  const LeatherBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xff24170f),
      image: DecorationImage(
        image: _leather,
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(Color(0x55140a04), BlendMode.darken),
      ),
    ),
    child: child,
  );
}

/// Leder für Kopfleisten (als `flexibleSpace` einer AppBar).
class LeatherBand extends StatelessWidget {
  const LeatherBand({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: Color(0xff2a1b12),
      image: DecorationImage(
        image: _leather,
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(Color(0x40140a04), BlendMode.darken),
      ),
      border: Border(bottom: BorderSide(color: PhexTokens.brass, width: 2)),
      boxShadow: [
        BoxShadow(
          color: Color(0x99140a02),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: SizedBox.expand(),
  );
}

AppBar phexAppBar({
  required Widget title,
  List<Widget>? actions,
  double height = 64,
  double? titleSpacing,
}) => AppBar(
  title: title,
  actions: actions,
  toolbarHeight: height,
  titleSpacing: titleSpacing,
  flexibleSpace: const LeatherBand(),
  backgroundColor: Colors.transparent,
  surfaceTintColor: Colors.transparent,
  elevation: 0,
  scrolledUnderElevation: 0,
);

/// Eine Buchseite: Pergament im hellen, geprägtes Leder mit Goldlinien im
/// dunklen Theme. [gutter] legt den Schatten des Buchfalzes an eine Seite.
class BookPage extends StatelessWidget {
  const BookPage({
    super.key,
    required this.child,
    this.gutter,
    this.forceLight = false,
  });

  final Widget child;
  final AxisDirection? gutter;
  final bool forceLight;

  @override
  Widget build(BuildContext context) {
    final dark = !forceLight && PhexTokens.of(context).dark;
    final gutterShadow = switch (gutter) {
      AxisDirection.right => const Positioned(
        top: 0,
        bottom: 0,
        right: 0,
        width: 46,
        child: _Shade(begin: Alignment.centerLeft, end: Alignment.centerRight),
      ),
      AxisDirection.left => const Positioned(
        top: 0,
        bottom: 0,
        left: 0,
        width: 46,
        child: _Shade(begin: Alignment.centerRight, end: Alignment.centerLeft),
      ),
      _ => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xff2a1e16) : const Color(0xffebd8ac),
        image: dark
            ? const DecorationImage(
                image: _leather,
                repeat: ImageRepeat.repeat,
                colorFilter: ColorFilter.mode(
                  Color(0x9e281a10),
                  BlendMode.darken,
                ),
              )
            : const DecorationImage(image: _parchment, fit: BoxFit.cover),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.15,
                      colors: dark
                          ? const [Color(0x00000000), Color(0x8c000000)]
                          : const [Color(0x007a4e1e), Color(0x667a4e1e)],
                      stops: const [.62, 1],
                    ),
                  ),
                ),
              ),
            ),
            if (dark)
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0x8cd9b36c)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0x40d9b36c)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ?gutterShadow,
            Positioned.fill(key: const ValueKey('page-content'), child: child),
          ],
        ),
      ),
    );
  }
}

class _Shade extends StatelessWidget {
  const _Shade({required this.begin, required this.end});

  final Alignment begin;
  final Alignment end;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          colors: const [Color(0x003c1e08), Color(0x523c1e08)],
        ),
      ),
    ),
  );
}

/// Schnitt der Buchblätter am Seitenrand.
class PageEdge extends StatelessWidget {
  const PageEdge({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 7,
    child: CustomPaint(painter: _EdgePainter(PhexTokens.of(context).dark)),
  );
}

class _EdgePainter extends CustomPainter {
  _EdgePainter(this.dark);

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()
      ..color = dark ? const Color(0xff3a2a1e) : const Color(0xffcdb684);
    final shade = Paint()
      ..color = dark ? const Color(0xff17100b) : const Color(0xff8e754a);
    for (var x = 0.0; x < size.width; x += 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), light);
      canvas.drawRect(Rect.fromLTWH(x + 1, 0, 1, size.height), shade);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.dark != dark;
}

/// Doppelte rote Randlinie eines Kontobuchs.
class LedgerMargin extends StatelessWidget {
  const LedgerMargin({super.key, this.left = 34});

  final double left;

  @override
  Widget build(BuildContext context) {
    final color = PhexTokens.of(context).dark
        ? const Color(0x59d9b36c)
        : const Color(0x807e2f22);
    return Positioned(
      left: left,
      top: 0,
      bottom: 0,
      width: 4,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: color),
              right: BorderSide(color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Runder Messingknopf für die Kopfleiste.
class BrassKnob extends StatelessWidget {
  const BrassKnob({super.key, required this.child, this.size = 44});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xff5a3f1e)),
      gradient: const RadialGradient(
        center: Alignment(-.3, -.45),
        colors: [Color(0xfff3dda8), Color(0xffb98f4e), PhexTokens.brassDark],
        stops: [0, .58, 1],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x8c000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: IconTheme.merge(
      data: const IconThemeData(color: Color(0xff2b1d12), size: 22),
      child: child,
    ),
  );
}

/// Bildmarke: Fuchs im W20 auf Pergament, Goldmedaillon auf Leder.
class PhexMark extends StatelessWidget {
  const PhexMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = PhexTokens.of(context).dark;
    if (dark) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0xb3000000), blurRadius: 8)],
        ),
        child: ClipOval(
          child: Transform.scale(
            scale: 1.04,
            child: Image.asset(
              'assets/marke-medaillon.png',
              excludeFromSemantics: true,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: PhexTokens.leatherInk, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xff3a2416), spreadRadius: 3),
          BoxShadow(color: Color(0xffb98f4e), spreadRadius: 4),
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
        image: const DecorationImage(
          image: AssetImage('assets/marke-fuchs.jpg'),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Initiale in Fraktur, rot-golden gefasst.
class Initial extends StatelessWidget {
  const Initial(this.text, {super.key, this.size = 64});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff8e3526), Color(0xff5e1f16)],
        ),
        border: Border.all(color: PhexTokens.brass, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0x99e3c078)),
        ),
        child: Text(
          text.characters.firstOrNull?.toUpperCase() ?? '',
          style: TextStyle(
            fontFamily: initialFont,
            fontSize: size * .74,
            height: 1,
            color: const Color(0xfff3e3bf),
          ),
        ),
      ),
    ),
  );
}

enum SealKind { fixed, preliminary, blocked, listed, open }

/// Wachssiegel mit Zeichen. Der Status steht zusätzlich immer als Text daneben.
class WaxSeal extends StatelessWidget {
  const WaxSeal(this.kind, {super.key, this.size = 64});

  final SealKind kind;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _SealPainter(kind)),
  );
}

class _SealPainter extends CustomPainter {
  _SealPainter(this.kind);

  final SealKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    canvas.scale(s);
    const c = Offset(32, 32);
    if (kind == SealKind.open || kind == SealKind.listed) {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xff4a2f18);
      final path = Path()..addOval(Rect.fromCircle(center: c, radius: 25));
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 8) {
          canvas.drawPath(metric.extractPath(d, d + 4), ring);
        }
      }
      final mark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff57422e);
      if (kind == SealKind.open) {
        canvas.drawPath(
          Path()
            ..moveTo(27, 27)
            ..arcToPoint(
              const Offset(34, 31.6),
              radius: const Radius.circular(5),
            )
            ..quadraticBezierTo(32, 32.6, 32, 35.6),
          mark,
        );
        canvas.drawCircle(
          const Offset(32, 42),
          2.2,
          mark..style = PaintingStyle.fill,
        );
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(21, 24)
            ..lineTo(31, 24)
            ..lineTo(31, 42)
            ..lineTo(21, 40)
            ..close()
            ..moveTo(43, 24)
            ..lineTo(33, 24)
            ..lineTo(33, 42)
            ..lineTo(43, 40)
            ..close(),
          mark..strokeWidth = 2.2,
        );
      }
      return;
    }
    final (outer, inner) = switch (kind) {
      SealKind.fixed => (PhexTokens.redSeal, const Color(0xff6e241a)),
      SealKind.preliminary => (PhexTokens.amberSeal, const Color(0xffad7a22)),
      _ => (PhexTokens.sootSeal, const Color(0xff2a1d17)),
    };
    final wax = Paint()..color = outer;
    canvas.drawCircle(c, 24, wax);
    for (var i = 0; i < 8; i++) {
      final angle = i * 3.14159265 / 4;
      canvas.drawCircle(c + Offset.fromDirection(angle, 24), 6, wax);
    }
    canvas.drawCircle(c, 19, Paint()..color = inner);
    canvas.drawCircle(
      c,
      19,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x55ffffff),
    );
    final mark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = kind == SealKind.preliminary
          ? const Color(0xff2b1d12)
          : const Color(0xfff3e3bf);
    switch (kind) {
      case SealKind.fixed:
        canvas.drawPath(
          Path()
            ..moveTo(23, 32)
            ..lineTo(29, 38)
            ..lineTo(41, 25),
          mark,
        );
      case SealKind.preliminary:
        canvas.drawLine(const Offset(32, 21), const Offset(32, 35), mark);
        canvas.drawCircle(
          const Offset(32, 42),
          2.5,
          mark..style = PaintingStyle.fill,
        );
      default:
        canvas.drawLine(const Offset(25, 25), const Offset(39, 39), mark);
        canvas.drawLine(const Offset(39, 25), const Offset(25, 39), mark);
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.kind != kind;
}

/// Kapitelkopf mit Mondsichel oder Stern und doppelter Linie.
class ChapterTitle extends StatelessWidget {
  const ChapterTitle(this.text, {super.key, this.star = false});

  final String text;
  final bool star;

  @override
  Widget build(BuildContext context) {
    final tokens = PhexTokens.of(context);
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(
            star ? Icons.auto_awesome : Icons.nightlight_round,
            size: 18,
            color: tokens.rubric,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: rubricStyle(context, size: compact ? 18 : 20)),
              const SizedBox(height: 2),
              Container(
                height: 4,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: tokens.rule),
                    bottom: BorderSide(color: tokens.softRule),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Gepunktete Führungslinie zwischen Posten und Betrag.
class DotLeader extends StatelessWidget {
  const DotLeader({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 6, right: 6, top: 12),
    child: CustomPaint(
      size: const Size(double.infinity, 2),
      painter: _DotPainter(PhexTokens.of(context).rule),
    ),
  );
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawCircle(Offset(x + 1, 1), .9, paint);
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color;
}

/// Dialog als Kontorblatt: Pergament im hellen, Leder mit Goldlinie im
/// dunklen Theme, jeweils mit Messingrahmen. Ersetzt AlertDialog.
class LedgerDialog extends StatelessWidget {
  const LedgerDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.insetPadding = const EdgeInsets.symmetric(
      horizontal: 40,
      vertical: 24,
    ),
    this.scrollable = false,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final EdgeInsets insetPadding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final tokens = PhexTokens.of(context);
    final dark = tokens.dark;
    const contentPadding = EdgeInsets.fromLTRB(24, 14, 24, 8);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
            child: Semantics(
              header: true,
              child: DefaultTextStyle.merge(
                style: titleStyle(context, 24),
                child: title,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: tokens.rule),
                  bottom: BorderSide(color: tokens.softRule),
                ),
              ),
            ),
          ),
        ],
        if (content case final content?)
          Flexible(
            child: scrollable
                ? SingleChildScrollView(padding: contentPadding, child: content)
                : Padding(padding: contentPadding, child: content),
          ),
        if (actions case final actions? when actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: actions,
            ),
          ),
      ],
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: insetPadding,
      shape: const RoundedRectangleBorder(),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 640),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xff2a1e16) : const Color(0xfff1e0b8),
              image: dark
                  ? const DecorationImage(
                      image: _leather,
                      repeat: ImageRepeat.repeat,
                      colorFilter: ColorFilter.mode(
                        Color(0x9e281a10),
                        BlendMode.darken,
                      ),
                    )
                  : const DecorationImage(image: _parchment, fit: BoxFit.cover),
              border: Border.all(color: PhexTokens.brass, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xb3000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                border: Border.all(
                  color: dark
                      ? const Color(0x8cd9b36c)
                      : const Color(0x8c4a2f18),
                ),
              ),
              child: Material(type: MaterialType.transparency, child: body),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pergamentzettel, der in beiden Themes hell bleibt.
class PriceSlip extends StatelessWidget {
  const PriceSlip({super.key, required this.child, this.warning = false});

  final Widget child;
  final bool warning;

  static final _lightTheme = tradeTheme(Brightness.light);

  @override
  Widget build(BuildContext context) => Theme(
    data: _lightTheme,
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xfff1e0b8),
        image: const DecorationImage(image: _parchment, fit: BoxFit.cover),
        border: Border.all(color: const Color(0xff4a2f18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73281405),
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      foregroundDecoration: warning
          ? BoxDecoration(
              border: Border.all(color: const Color(0xff9a6a1c), width: 2),
            )
          : null,
      child: Container(
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        decoration: BoxDecoration(
          color: warning ? PhexTokens.warnFill : null,
          border: Border.all(color: const Color(0x8c4a2f18)),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Color(0xff2b1d12)),
          child: child,
        ),
      ),
    ),
  );
}

ButtonStyle _plaqueStyle() => ButtonStyle(
  foregroundColor: const WidgetStatePropertyAll(Color(0xff2b1d12)),
  minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22)),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
      side: BorderSide(color: Color(0xff4e3515)),
    ),
  ),
  textStyle: const WidgetStatePropertyAll(
    TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w700, fontSize: 18),
  ),
  overlayColor: const WidgetStatePropertyAll(Color(0x1fffffff)),
  elevation: const WidgetStatePropertyAll(0),
  backgroundBuilder: (context, states, child) {
    final disabled = states.contains(WidgetState.disabled);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: disabled
              ? const [Color(0xffcfc2a6), Color(0xffa99d84)]
              : const [
                  PhexTokens.brassLight,
                  PhexTokens.brass,
                  Color(0xffa67c3c),
                ],
        ),
        boxShadow: disabled
            ? null
            : const [
                BoxShadow(
                  color: Color(0x59000000),
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.passthrough,
        children: [
          if (!disabled) ...[
            const Positioned(left: 7, top: 0, bottom: 0, child: _Rivet()),
            const Positioned(right: 7, top: 0, bottom: 0, child: _Rivet()),
          ],
          ?child,
        ],
      ),
    );
  },
);

class _Rivet extends StatelessWidget {
  const _Rivet();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xff6b4a1e),
      ),
    ),
  );
}

ButtonStyle _leatherStyle() => ButtonStyle(
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.disabled)
        ? const Color(0x99f3e3bf)
        : const Color(0xfff3e3bf),
  ),
  minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
  side: const WidgetStatePropertyAll(BorderSide(color: PhexTokens.leatherInk)),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
  ),
  textStyle: const WidgetStatePropertyAll(
    TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w700, fontSize: 18),
  ),
  overlayColor: const WidgetStatePropertyAll(Color(0x1fe9c987)),
  backgroundBuilder: (context, states, child) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(4),
      color: const Color(0xff3a2416),
      image: const DecorationImage(
        image: _leather,
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(Color(0x59190d06), BlendMode.darken),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x59e3c078)),
        borderRadius: BorderRadius.circular(2),
      ),
      child: child,
    ),
  ),
);

/// Auswahlfeld mit Theme-Farben. Behält beim Themewechsel seinen Wert.
class LedgerSelect<T> extends StatelessWidget {
  const LedgerSelect({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<(T, String)> choices;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PhexTokens.of(context);
    return DropdownButtonFormField<T>(
      key: ValueKey((value, theme.brightness)),
      initialValue: value,
      dropdownColor: tokens.dark
          ? const Color(0xff2e2219)
          : const Color(0xfff1e0b8),
      borderRadius: const BorderRadius.all(Radius.circular(3)),
      elevation: 6,
      menuMaxHeight: 380,
      icon: const Icon(Icons.arrow_drop_down),
      iconEnabledColor: tokens.rubric,
      style: theme.textTheme.bodyLarge?.copyWith(color: tokens.ink),
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      selectedItemBuilder: (_) => [
        for (final (_, name) in choices)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
      ],
      items: [
        for (final (id, name) in choices)
          DropdownMenuItem(
            value: id,
            child: Container(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: tokens.softRule),
                  left: BorderSide(
                    width: 3,
                    color: id == value ? tokens.rubric : Colors.transparent,
                  ),
                ),
              ),
              child: Text(name, overflow: TextOverflow.ellipsis),
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

ThemeData tradeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final t = dark ? PhexTokens.darkTokens : PhexTokens.light;
  final menu = dark ? const Color(0xff2e2219) : const Color(0xfff1e0b8);
  final focus = dark ? const Color(0xff6cc2ba) : PhexTokens.tealSeal;
  final box = OutlineInputBorder(
    borderRadius: BorderRadius.circular(2),
    borderSide: BorderSide(color: t.rule),
  );
  final scheme =
      ColorScheme.fromSeed(
        seedColor: PhexTokens.tealSeal,
        brightness: brightness,
      ).copyWith(
        surface: t.page,
        onSurface: t.ink,
        onSurfaceVariant: t.muted,
        surfaceContainerLowest: menu,
        surfaceContainerLow: menu,
        surfaceContainer: menu,
        surfaceContainerHigh: menu,
        surfaceContainerHighest: menu,
        primary: focus,
        onPrimary: dark ? const Color(0xff1c1a19) : Colors.white,
        secondary: t.rubric,
        tertiary: t.gold,
        secondaryContainer: t.selection,
        onSecondaryContainer: t.ink,
        outline: t.rule,
        outlineVariant: t.softRule,
        error: dark ? const Color(0xffe39a86) : const Color(0xff8a3324),
      );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: bodyFont,
    colorScheme: scheme,
    extensions: [t],
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: menu,
    dividerColor: t.softRule,
    dividerTheme: DividerThemeData(color: t.softRule, space: 1),
    iconTheme: IconThemeData(color: t.muted),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.field,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      labelStyle: TextStyle(fontFamily: rubricFont, color: t.muted),
      floatingLabelStyle: TextStyle(fontFamily: rubricFont, color: t.rubric),
      enabledBorder: box,
      border: box,
      disabledBorder: box.copyWith(borderSide: BorderSide(color: t.softRule)),
      focusedBorder: box.copyWith(
        borderSide: BorderSide(color: focus, width: 2),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: focus,
      selectionColor: focus.withAlpha(80),
      selectionHandleColor: focus,
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0x52000000) : const Color(0x73fff8e4),
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(2),
        side: BorderSide(color: t.rule),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: menu,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: titleFont,
        fontWeight: FontWeight.w700,
        fontSize: 24,
        color: t.ink,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: PhexTokens.brass, width: 2),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: menu,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: BorderSide(color: t.rule),
      ),
      textStyle: TextStyle(fontFamily: bodyFont, fontSize: 17, color: t.ink),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xff2e1e14),
      contentTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 17,
        color: Color(0xfff3e3bf),
      ),
      actionTextColor: PhexTokens.leatherInk,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(3)),
        side: BorderSide(color: PhexTokens.brass),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xff2a1b12),
      foregroundColor: PhexTokens.leatherInk,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: PhexTokens.leatherInk),
      actionsIconTheme: IconThemeData(color: PhexTokens.leatherInk),
      titleTextStyle: TextStyle(
        fontFamily: titleFont,
        fontWeight: FontWeight.w700,
        fontSize: 25,
        color: PhexTokens.leatherInk,
        shadows: [
          Shadow(color: Color(0xff6b4a1e), offset: Offset(0, 1)),
          Shadow(color: Color(0xcc000000), offset: Offset(0, 2), blurRadius: 3),
        ],
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: _plaqueStyle()),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _leatherStyle()),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.rubric,
        textStyle: const TextStyle(
          fontFamily: titleFont,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.tabIdle,
      selectedColor: t.tabActive,
      checkmarkColor: t.rubric,
      labelStyle: TextStyle(fontFamily: titleFont, fontSize: 16, color: t.ink),
      side: BorderSide(color: t.softRule),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(PhexTokens.brassLight),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? PhexTokens.tealSeal
            : const Color(0xff1e130c),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(PhexTokens.brass),
      thumbIcon: const WidgetStatePropertyAll(null),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.fromLTRB(26, 0, 0, 12),
      expandedAlignment: Alignment.centerLeft,
      iconColor: t.rubric,
      collapsedIconColor: t.rubric,
      textColor: t.rubric,
      collapsedTextColor: t.rubric,
    ),
    listTileTheme: ListTileThemeData(
      textColor: t.ink,
      iconColor: t.muted,
      selectedColor: t.rubric,
      selectedTileColor: t.selection,
      titleTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 19,
        color: t.ink,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 15,
        color: t.muted,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: t.rule, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? PhexTokens.tealSeal : null,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.rubric),
    badgeTheme: const BadgeThemeData(
      backgroundColor: PhexTokens.bookmark,
      textColor: Color(0xfffbeed2),
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: Color(0xf02e1e14),
        borderRadius: BorderRadius.all(Radius.circular(3)),
      ),
      textStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 15,
        color: Color(0xfff3e3bf),
      ),
    ),
  );
  TextStyle? figures(TextStyle? style, [double? size]) =>
      style?.copyWith(fontSize: size, fontFeatures: _figures, color: t.ink);
  TextStyle? heading(TextStyle? style, double size) => style?.copyWith(
    fontFamily: titleFont,
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1.1,
    color: t.ink,
  );
  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      bodyLarge: figures(text.bodyLarge, 19),
      bodyMedium: figures(text.bodyMedium, 17),
      bodySmall: figures(text.bodySmall, 15)?.copyWith(color: t.muted),
      labelLarge: text.labelLarge?.copyWith(
        fontFamily: rubricFont,
        fontSize: 16,
        letterSpacing: 1,
        color: t.rubric,
      ),
      titleMedium: figures(text.titleMedium, 19),
      titleLarge: heading(text.titleLarge, 23),
      headlineSmall: heading(
        text.headlineSmall,
        34,
      )?.copyWith(fontFeatures: _figures),
      headlineMedium: heading(text.headlineMedium, 36),
    ),
  );
}
