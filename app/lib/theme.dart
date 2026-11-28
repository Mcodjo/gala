import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Charte Codly : violet, encre, lime. Voir branding/kit/GUIDE.md.
class C {
  static const ink = Color(0xFF0F0B2E);
  static const violet = Color(0xFF5B2EFF);
  static const violetDeep = Color(0xFF3A1BB8);
  static const lime = Color(0xFFB8F34A);
  static const sky = Color(0xFF9AD9FF);
  static const coral = Color(0xFFFF5C8A);
  static const paper = Color(0xFFF6F5FF);
  static const muted = Color(0xFF6B6790);
  static const white = Colors.white;
}

ThemeData codlyTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.violet, primary: C.violet, surface: C.white),
    scaffoldBackgroundColor: C.violet,
  );
  return base.copyWith(textTheme: GoogleFonts.montserratTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink));
}

TextStyle ts(double size, {FontWeight w = FontWeight.w800, Color color = C.ink, double? spacing}) =>
    GoogleFonts.montserrat(fontSize: size, fontWeight: w, color: color, letterSpacing: spacing);

/// Carte a contour epais et ombre dure.
class ChunkyCard extends StatelessWidget {
  const ChunkyCard({super.key, required this.child, this.color = C.white, this.padding = const EdgeInsets.all(16), this.radius = 26});
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: C.ink, width: 3),
          boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 6))],
        ),
        child: child,
      );
}

enum Tone { lime, white, sky, coral }

class ChunkyButton extends StatelessWidget {
  const ChunkyButton(this.label, {super.key, required this.onPressed, this.tone = Tone.lime});
  final String label;
  final VoidCallback? onPressed;
  final Tone tone;

  Color get _bg => switch (tone) { Tone.lime => C.lime, Tone.white => C.white, Tone.sky => C.sky, Tone.coral => C.coral };

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onPressed == null ? .5 : 1,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            height: 54,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.ink, width: 3),
              boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 5))],
            ),
            child: Text(label.toUpperCase(), style: ts(15, spacing: .9)),
          ),
        ),
      );
}

class StarIcon extends StatelessWidget {
  const StarIcon({super.key, this.on = true, this.size = 28});
  final bool on;
  final double size;
  @override
  Widget build(BuildContext context) =>
      Icon(Icons.star_rounded, size: size, color: on ? C.lime : C.ink.withValues(alpha: .25), shadows: on ? const [Shadow(color: C.ink, blurRadius: 0, offset: Offset(0, 2))] : null);
}
