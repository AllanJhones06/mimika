import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'audio.dart';

const ink = Color(0xff160e17);
const cream = Color(0xfffff4e8);
const paper = Color(0xfffff9df);
const lavender = Color(0xffeee1fc);
const green = Color(0xff63db29);
const yellow = Color(0xffffd61c);
const pink = Color(0xffff5274);
const blue = Color(0xff35bfef);
const teamColors = [
  yellow,
  blue,
  pink,
  green,
  Color(0xffc598f9),
  Color(0xffffa24d),
  Color(0xff43d3ab),
  Color(0xffff89c8),
];

TextStyle lettering(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w900,
}) => TextStyle(
  fontFamily: 'Nunito',
  color: color,
  fontWeight: weight,
  fontSize: size,
  height: 1.06,
);

TextStyle teamLettering(
  double size, {
  FontWeight weight = FontWeight.w700,
  Color color = ink,
}) => TextStyle(
  fontFamily: 'Roboto',
  fontSize: size,
  fontWeight: weight,
  color: color,
);

class OutlineText extends StatelessWidget {
  const OutlineText(this.label, {super.key, required this.size});
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = lettering(size, color: Colors.white, weight: FontWeight.w900);
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            maxLines: 1,
            style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = size * .245
                ..color = ink,
            ),
          ),
        ),
        Text(label, maxLines: 1, style: style),
      ],
    );
  }
}

class GameButton extends StatelessWidget {
  const GameButton(
    this.label,
    this.color,
    this.onTap, {
    super.key,
    this.icon,
    this.art,
    this.size = 23,
    this.height = 57,
    this.outline = true,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? art;
  final double size, height;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final top = Color.lerp(color, Colors.white, .24)!;
    final bottom = Color.lerp(color, ink, .18)!;
    final callback = onTap;
    void activate() {
      ButtonSound.play(context);
      callback!();
    }

    return Semantics(
      button: onTap != null,
      onTap: callback == null ? null : activate,
      label: label,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: 1,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: callback == null ? null : activate,
              borderRadius: BorderRadius.circular(height),
              child: Ink(
                height: height,
                decoration: BoxDecoration(
                  border: Border.all(color: ink, width: 3.3),
                  borderRadius: BorderRadius.circular(height),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [top, color, color, bottom],
                    stops: const [0, .41, .84, 1],
                  ),
                  boxShadow: const [
                    BoxShadow(color: ink, offset: Offset(0, 3)),
                    BoxShadow(color: Color(0xffefcfab), offset: Offset(0, 7)),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 8,
                      top: 5,
                      child: CustomPaint(
                        size: const Size(25, 19),
                        painter: _Gloss(Colors.white.withValues(alpha: .59)),
                      ),
                    ),
                    Positioned(
                      right: 11,
                      child: CustomPaint(
                        size: const Size(23, 31),
                        painter: _Strokes(
                          outline
                              ? const Color(0xffffe035)
                              : ink.withValues(alpha: .53),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 23),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (art != null) ...[
                              Image.asset(
                                'assets/art/$art.png',
                                width: size * 1.52,
                                height: size * 1.25,
                                excludeFromSemantics: true,
                              ),
                              SizedBox(width: size * .45),
                            ] else if (icon != null) ...[
                              Icon(icon, color: ink, size: size * 1.18),
                              SizedBox(width: size * .37),
                            ],
                            if (outline)
                              OutlineText(label, size: size)
                            else
                              Text(label, style: lettering(size), maxLines: 1),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Gloss extends CustomPainter {
  const _Gloss(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(1, 15)
      ..quadraticBezierTo(5, 4, 20, 2);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Gloss oldDelegate) => oldDelegate.color != color;
}

class _Strokes extends CustomPainter {
  const _Strokes(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(5, 8), const Offset(12, 3), p);
    canvas.drawLine(const Offset(7, 15), const Offset(18, 15), p);
    canvas.drawLine(const Offset(5, 22), const Offset(12, 27), p);
  }

  @override
  bool shouldRepaint(_Strokes oldDelegate) => oldDelegate.color != color;
}

class GameBadge extends StatelessWidget {
  const GameBadge(
    this.label, {
    super.key,
    this.color = lavender,
    this.icon,
    this.size = 15,
    this.textStyle,
  });
  final String label;
  final Color color;
  final IconData? icon;
  final double size;
  final TextStyle? textStyle;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: ink, width: 2.4),
      borderRadius: BorderRadius.circular(36),
      boxShadow: const [BoxShadow(color: ink, offset: Offset(0, 2))],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: size + 5),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: textStyle ?? lettering(size),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.color = paper,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: ink, width: 2.5),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(color: Color(0xffeac6a8), offset: Offset(0, 4)),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class RoundControl extends StatelessWidget {
  const RoundControl(this.icon, this.label, this.onTap, {super.key});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: paper,
      shape: const CircleBorder(side: BorderSide(color: ink, width: 2.6)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          ButtonSound.play(context);
          onTap();
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: ink, size: 27, semanticLabel: label),
        ),
      ),
    ),
  );
}

class DoodlePaper extends CustomPainter {
  const DoodlePaper();
  static const _icons = [
    Icons.movie_creation_outlined,
    Icons.star_border_rounded,
    Icons.pets_outlined,
    Icons.electric_bolt_outlined,
    Icons.sports_basketball_outlined,
    Icons.photo_camera_outlined,
    Icons.cases_outlined,
    Icons.mic_none_rounded,
    Icons.restaurant_menu_rounded,
    Icons.theater_comedy_outlined,
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(79);
    final columns = math.max(4, (size.width / 60).round());
    for (double y = 10; y < size.height; y += 58) {
      for (int column = 0; column < columns; column++) {
        final cell = size.width / columns;
        final icon = _icons[random.nextInt(_icons.length)];
        final x = column * cell + 6 + random.nextDouble() * (cell - 29);
        final scale = 19 + random.nextDouble() * 14;
        final painter = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              color: const Color(0xffedc5a4).withValues(alpha: .53),
              fontSize: scale,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(x, y + random.nextDouble() * 20);
        canvas.rotate((random.nextDouble() - .5) * .9);
        painter.paint(canvas, Offset.zero);
        canvas.restore();
        painter.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(DoodlePaper oldDelegate) => false;
}

class CardRays extends CustomPainter {
  const CardRays();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -.16),
          radius: .8,
          colors: [Color(0xfffffce6), Color(0xffffdf75), Color(0xffffca43)],
        ).createShader(rect),
    );
    final center = Offset(size.width / 2, size.height * .46);
    final radius = size.longestSide * 1.3;
    final paint = Paint()..color = const Color(0x34fffdf0);
    for (var index = 0; index < 13; index++) {
      final angle = index * math.pi * 2 / 13;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          angle,
          .20,
          false,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CardRays oldDelegate) => false;
}
