import 'package:flutter/material.dart';
import '../core/game.dart';
import '../core/theme.dart';

/// The BinGo app mark: a bin with the three material shapes.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    final p = Paint();
    canvas.drawRRect(RRect.fromLTRBR(0, 0, 100, 100, const Radius.circular(28)), p..color = C.forest3);
    canvas.drawRRect(RRect.fromLTRBR(25, 20, 75, 82, const Radius.circular(10)), p..color = C.bg);
    canvas.drawRRect(RRect.fromLTRBR(33, 30, 67, 37, const Radius.circular(3.5)), p..color = C.forest);
    canvas.drawCircle(const Offset(37, 58), 6.5, p..color = C.plastic);
    canvas.drawRRect(RRect.fromLTRBR(45, 51.5, 58, 64.5, const Radius.circular(2.5)), p..color = C.paper);
    canvas.drawPath(Path()..moveTo(61, 64.5)..lineTo(67.5, 52)..lineTo(74, 64.5)..close(), p..color = C.glass);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Logo extends StatelessWidget {
  final bool light;
  const Logo({super.key, this.light = true});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const LogoMark(),
        const SizedBox(width: 10),
        Text('BinGo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: light ? Colors.white : C.forest)),
      ]);
}

Color materialColor(String m) => Color(materials[m]?.color ?? 0xFF888888);

IconData materialIcon(String m) => switch (m) {
      'paper' => Icons.newspaper_rounded,
      'glass' => Icons.wine_bar_rounded,
      _ => Icons.local_drink_outlined,
    };

class BinIcon extends StatelessWidget {
  final String material;
  final double size;
  const BinIcon(this.material, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: materialColor(material).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(materialIcon(material), color: materialColor(material), size: size * 0.5),
      );
}

class Pill extends StatelessWidget {
  final Widget child;
  final Color bg, fg;
  final EdgeInsets padding;
  const Pill(this.child, {super.key, this.bg = C.sun, this.fg = C.forest, this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6)});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13),
          child: IconTheme.merge(data: IconThemeData(color: fg, size: 16), child: child),
        ),
      );
}

enum BtnKind { forest, sun, outline, ghostLight, plain }

class Btn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final bool busy;
  final double height;
  final Widget? trailing;
  const Btn(this.label, {super.key, this.icon, this.onPressed, this.kind = BtnKind.forest, this.busy = false, this.height = 54, this.trailing});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      BtnKind.forest => (C.forest, Colors.white, null),
      BtnKind.sun => (C.sun, C.forest, null),
      BtnKind.outline => (Colors.white, C.ink, const BorderSide(color: C.line, width: 1.5)),
      BtnKind.ghostLight => (Colors.transparent, Colors.white, const BorderSide(color: Color(0x59FFFFFF), width: 1.5)),
      BtnKind.plain => (Colors.transparent, C.ink2, null),
    };
    final enabled = onPressed != null && !busy;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TextButton(
        onPressed: enabled ? onPressed : null,
        style: TextButton.styleFrom(
          backgroundColor: enabled ? bg : bg.withValues(alpha: bg.a * 0.5),
          foregroundColor: fg,
          disabledForegroundColor: fg.withValues(alpha: 0.7),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: border ?? BorderSide.none),
          textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 16),
          padding: EdgeInsets.symmetric(horizontal: trailing != null ? 10 : 16),
        ),
        child: busy
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg))
            : Row(
                mainAxisAlignment: trailing != null ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                children: [
                  if (trailing != null) const SizedBox(width: 12),
                  if (icon != null) ...[Icon(icon, size: 21), const SizedBox(width: 10)],
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  if (trailing != null) trailing!,
                ],
              ),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
        child: child,
      );
}

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  final bool me;
  const Avatar(this.name, {super.key, this.size = 34, this.me = false});

  static const _palette = [
    (Color(0xFFF8DCCB), Color(0xFFC8562C)),
    (Color(0xFFDCE7FB), Color(0xFF2F6BE0)),
    (Color(0xFFD8EEE3), Color(0xFF1F7A4F)),
    (Color(0xFFF6E7C8), Color(0xFF9A6A10)),
    (Color(0xFFEADCF5), Color(0xFF7B3FA8)),
  ];

  @override
  Widget build(BuildContext context) {
    var h = 0;
    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    final (bg, fg) = me ? (C.sun, C.forest) : _palette[h % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(initials(name), style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: size * 0.42)),
    );
  }
}

class Chip2 extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final Color? dot;
  const Chip2(this.label, {super.key, required this.on, required this.onTap, this.dot});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: on ? C.forest : Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 3, offset: Offset(0, 1))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (dot != null) ...[Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)), const SizedBox(width: 7)],
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: on ? Colors.white : C.ink)),
          ]),
        ),
      );
}

void toast(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

Future<T?> sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: child,
      ),
    );

class Spinner extends StatelessWidget {
  final Color color;
  const Spinner({super.key, this.color = C.forest});
  @override
  Widget build(BuildContext context) => Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: color)));
}
