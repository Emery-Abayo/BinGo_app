import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'scan_screen.dart';

class SuccessScreen extends StatelessWidget {
  final DropResult result;
  final Bin bin;
  const SuccessScreen({super.key, required this.result, required this.bin});

  @override
  Widget build(BuildContext context) {
    final name = context.read<AppState>().profile?.name ?? '';
    final mat = materials[bin.material]!;
    Widget card(Widget child, {EdgeInsets padding = const EdgeInsets.fromLTRB(20, 16, 20, 16)}) =>
        AppCard(color: C.forest2, padding: padding, child: child);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: C.forest,
        body: SafeArea(
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 40, 18, 12),
              child: Column(children: [
                _BigCircle(points: result.points),
                const SizedBox(height: 30),
                Text('Nice drop, ${firstName(name)}', style: h1.copyWith(color: Colors.white), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('${result.items} ${mat.label.toLowerCase()} item${result.items > 1 ? 's' : ''} logged at ${bin.name}.',
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 24),
                card(Column(children: [
                  for (final l in result.lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Expanded(child: Text(l.label, style: const TextStyle(color: Colors.white70, fontSize: 15))),
                        Text('+${l.pts}', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                      ]),
                    ),
                  const Divider(color: Color(0x26FFFFFF), height: 24),
                  Row(children: [
                    const Expanded(child: Text('New balance', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: Colors.white))),
                    Text('${fmt(result.newBalance)} pts', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24, color: C.sun)),
                  ]),
                ])),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: card(
                      Row(children: [
                        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF08A4B), size: 18),
                        const SizedBox(width: 8),
                        Flexible(child: Text('Streak now ${result.streak} day${result.streak > 1 ? 's' : ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14))),
                      ]),
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: card(
                      Row(children: [
                        const Icon(Icons.inventory_2_outlined, color: C.sun, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(result.chestOpened ? 'Chest opened!' : '${result.chestDrops} of $chestSize to chest',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                        ),
                      ]),
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ]),
                const Spacer(),
                Row(children: [
                  Expanded(
                    child: Btn('Scan another', kind: BtnKind.ghostLight, onPressed: () {
                      Navigator.of(context).pushReplacement(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const ScanScreen()));
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Btn('Done', kind: BtnKind.sun, onPressed: () {
                      context.read<AppState>().setTab(0);
                      Navigator.of(context).pop();
                    }),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _BigCircle extends StatefulWidget {
  final int points;
  const _BigCircle({required this.points});
  @override
  State<_BigCircle> createState() => _BigCircleState();
}

class _BigCircleState extends State<_BigCircle> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 290,
      height: 210,
      child: Stack(alignment: Alignment.center, children: [
        // confetti
        for (var i = 0; i < 14; i++)
          Builder(builder: (context) {
            final a = i / 14 * 2 * pi;
            final r = 122.0 + (i % 3) * 12;
            const colors = [C.sun, C.red, C.plastic, Color(0xFF5FD3A5), Colors.white];
            return AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                final t = Curves.easeOut.transform(_c.value);
                return Transform.translate(
                  offset: Offset(cos(a) * r * t, sin(a) * r * t * 0.85),
                  child: Transform.rotate(
                    angle: a + pi / 2,
                    child: Opacity(opacity: t, child: Container(width: 4, height: 12, decoration: BoxDecoration(color: colors[i % 5], borderRadius: BorderRadius.circular(3)))),
                  ),
                );
              },
            );
          }),
        ScaleTransition(
          scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(color: C.sun, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 8)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('+${widget.points}', style: const TextStyle(fontSize: 62, fontWeight: FontWeight.w800, color: C.forest, height: 1, letterSpacing: -1.5)),
              const Text('points', style: TextStyle(fontWeight: FontWeight.w600, color: C.forest)),
            ]),
          ),
        ),
      ]),
    );
  }
}
