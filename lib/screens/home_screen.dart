import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _api = context.read<AppState>().api;
  late final Future<List<Group>> _groups = _api.groups();
  late final Stream<Goal?> _goal = _api.goal();

  List<String> _notes(Profile p, Goal? goal) => [
        if (!p.droppedToday && p.streak > 0) 'Your ${p.streak}-day streak ends tonight. Drop something today to keep it.',
        if (p.chestDrops < chestSize)
          '${chestSize - p.chestDrops} more drop${chestSize - p.chestDrops > 1 ? 's' : ''} this week opens your chest (+$chestBonus pts).',
        if (goal != null) '${fmt(max(0, goal.target - goal.count))} drops to go on the city goal.',
      ];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppState>().profile!;
    return FutureBuilder<List<Group>>(
      future: _groups,
      builder: (context, gsnap) {
        final hood = gsnap.data?.where((g) => g.id == p.neighbourhood).map((g) => g.name).firstOrNull;
        return StreamBuilder<Goal?>(
          stream: _goal,
          builder: (context, goalSnap) {
            final goal = goalSnap.data;
            final notes = _notes(p, goal);
            return SafeArea(
              bottom: false,
              child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hi, ${firstName(p.name)}', style: h1, overflow: TextOverflow.ellipsis),
                      if (hood != null)
                        Row(children: [const Icon(Icons.place_outlined, size: 16, color: C.ink2), const SizedBox(width: 3), Text(hood, style: small)]),
                    ]),
                  ),
                  _RoundButton(
                    onTap: () => sheet(context, _NotesSheet(notes)),
                    child: Stack(clipBehavior: Clip.none, children: [
                      const Icon(Icons.notifications_none_rounded, size: 22),
                      if (notes.isNotEmpty)
                        Positioned(right: 2, top: 1, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle))),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(onTap: () => sheet(context, _AccountSheet(p, hood)), child: Avatar(p.name, size: 42, me: true)),
                ]),
                const SizedBox(height: 18),
                _PointsCard(p),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _StreakCard(p)),
                    const SizedBox(width: 12),
                    Expanded(child: _ChestCard(p)),
                  ]),
                ),
                if (goal != null) ...[
                  const SizedBox(height: 22),
                  Row(children: [
                    Expanded(child: Text(hood != null ? '$hood goal' : 'City goal', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                    Text('${monthDaysLeft()} days left', style: small),
                  ]),
                  const SizedBox(height: 10),
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: C.greenSoft, borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.park_outlined, color: C.green, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.35))),
                      ]),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: LinearProgressIndicator(value: min(1, goal.count / goal.target), minHeight: 9, backgroundColor: C.line, color: C.forest),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: Text('${fmt(goal.count)} drops', style: bold)),
                        Text('You added ${fmt(p.monthDrops)}', style: small),
                      ]),
                    ]),
                  ),
                ],
              ]),
            );
          },
        );
      },
    );
  }
}

class _RoundButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _RoundButton({required this.child, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 42, height: 42, child: Center(child: child))),
      );
}

class _PointsCard extends StatelessWidget {
  final Profile p;
  const _PointsCard(this.p);

  @override
  Widget build(BuildContext context) {
    final lv = levelInfo(p.lifetimePoints);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(26)),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your points', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                decoration: BoxDecoration(color: C.sun, borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  FittedBox(child: Text(fmt(p.points), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: C.forest, letterSpacing: -0.8))),
                  const SizedBox(width: 6),
                  const Text('pts', style: TextStyle(fontWeight: FontWeight.w700, color: C.forest)),
                ]),
              ),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 6, children: [
                Pill(Text('+${fmt(p.todayPoints)} today'), bg: C.forest2, fg: C.sun),
                if (p.streak > 0) Pill(Text('${p.streak}-day streak'), bg: C.forest2, fg: C.sun),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Column(children: [
            SizedBox(
              width: 88,
              height: 88,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: lv.progress, strokeWidth: 8, color: C.sun, backgroundColor: C.forest3, strokeCap: StrokeCap.round)),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Level', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text('${lv.level}', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1)),
                ]),
              ]),
            ),
            const SizedBox(height: 6),
            Text('${fmt(lv.toNext)} pts to level ${lv.level + 1}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ]),
        const SizedBox(height: 18),
        Btn('Scan a bin', icon: Icons.qr_code_scanner_rounded, kind: BtnKind.sun, onPressed: () => Shell.openScan(context)),
      ]),
    );
  }
}

class _StatHeader extends StatelessWidget {
  final IconData icon;
  final Color fg, bg;
  final String label;
  const _StatHeader(this.icon, this.fg, this.bg, this.label);
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 30, height: 30, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: fg, size: 17)),
        const SizedBox(width: 8),
        Flexible(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
      ]);
}

class _StreakCard extends StatelessWidget {
  final Profile p;
  const _StreakCard(this.p);
  @override
  Widget build(BuildContext context) {
    final past = p.droppedToday ? p.streak - 1 : p.streak;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _StatHeader(Icons.local_fire_department_rounded, C.red, Color(0xFFFDE4DC), 'Streak'),
        const SizedBox(height: 10),
        Text.rich(TextSpan(children: [
          TextSpan(text: '${p.streak}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const TextSpan(text: ' days', style: muted),
        ])),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == 6 ? (p.droppedToday ? C.forest : Colors.white) : (6 - i <= past ? C.forest : C.line),
                  border: i == 6 && !p.droppedToday ? Border.all(color: C.red, width: 2) : null,
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

class _ChestCard extends StatelessWidget {
  final Profile p;
  const _ChestCard(this.p);
  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _StatHeader(Icons.inventory_2_outlined, Color(0xFFB8860B), C.sunSoft, 'Weekly chest'),
          const SizedBox(height: 10),
          Text.rich(TextSpan(children: [
            TextSpan(text: '${p.chestDrops}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const TextSpan(text: ' of $chestSize drops', style: muted),
          ])),
          const SizedBox(height: 18),
          Row(children: [
            for (var i = 0; i < chestSize; i++)
              Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(right: i < chestSize - 1 ? 6 : 0),
                  decoration: BoxDecoration(color: i < p.chestDrops ? C.sun : C.line, borderRadius: BorderRadius.circular(4)),
                ),
              ),
          ]),
        ]),
      );
}

class _NotesSheet extends StatelessWidget {
  final List<String> notes;
  const _NotesSheet(this.notes);
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('For you', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (notes.isEmpty) const Text("You're all caught up.", style: muted),
        for (final n in notes)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(border: Border.all(color: C.line, width: 1.5), borderRadius: BorderRadius.circular(16)),
            child: Text(n, style: const TextStyle(fontSize: 15)),
          ),
      ]);
}

class _AccountSheet extends StatelessWidget {
  final Profile p;
  final String? hood;
  const _AccountSheet(this.p, this.hood);

  Widget _stat(String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: Border.all(color: C.line, width: 1.5), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), Text(l, style: small)]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final api = context.read<AppState>().api;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Avatar(p.name, size: 54, me: true),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            if (hood != null) Text(hood!, style: small),
          ]),
        ),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        _stat(fmt(p.totalDrops), 'drops'),
        const SizedBox(width: 8),
        _stat(fmt(p.lifetimePoints), 'pts earned'),
        const SizedBox(width: 8),
        _stat('${max(p.bestStreak, p.streak)}', 'best streak'),
      ]),
      const SizedBox(height: 18),
      Btn('Sign out', icon: Icons.logout_rounded, kind: BtnKind.outline, onPressed: () {
        Navigator.pop(context);
        api.signOut();
      }),
      const SizedBox(height: 10),
      Text('BinGo 1.0.0 · ${api.isDemo ? 'demo mode' : 'connected'}', style: small),
    ]);
  }
}
