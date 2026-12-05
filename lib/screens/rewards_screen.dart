import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

IconData rewardIcon(String icon) => switch (icon) {
      'bus' => Icons.directions_bus_outlined,
      'basket' => Icons.shopping_basket_outlined,
      'fork' => Icons.restaurant_rounded,
      'bike' => Icons.pedal_bike_rounded,
      'coffee' => Icons.coffee_outlined,
      _ => Icons.card_giftcard_rounded,
    };

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});
  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  static const _cats = [('all', 'All'), ('food', 'Food'), ('transport', 'Transport'), ('shops', 'Shops')];
  late final _api = context.read<AppState>().api;
  late final Future<List<Reward>> _rewards = _api.rewards();
  late final Stream<List<Redemption>> _reds = _api.redemptions();
  String _cat = 'all';

  Future<void> _confirm(Reward r, Profile p) async {
    final ok = await sheet<bool>(
      context,
      _ConfirmSheet(reward: r, points: p.points),
    );
    if (ok != true || !mounted) return;
    try {
      final red = await _api.redeem(r);
      if (mounted) sheet(context, _CodeSheet([red]));
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppState>().profile!;
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
        Row(children: [
          const Expanded(child: Text('Rewards', style: h1)),
          Pill(Text('${fmt(p.points)} pts', style: const TextStyle(fontSize: 16)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
        ]),
        StreamBuilder<List<Redemption>>(
          stream: _reds,
          builder: (context, snap) {
            final ready = (snap.data ?? const []).where((r) => r.status == 'ready').toList();
            if (ready.isEmpty) return const SizedBox(height: 4);
            final r = ready.first;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              GestureDetector(onTap: () => sheet(context, _CodeSheet([r])), child: _Ticket(r)),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.info_outline_rounded, size: 15, color: C.ink2),
                const SizedBox(width: 6),
                Expanded(child: Text('Show this code at ${r.partner}. They confirm it on their side.', style: small)),
              ]),
              if (ready.length > 1)
                TextButton(
                  onPressed: () => sheet(context, _CodeSheet(ready)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: C.ink),
                  child: Text('+${ready.length - 1} more ready to use', style: const TextStyle(fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
                ),
            ]);
          },
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (k, l) in _cats) ...[
              Chip2(l, on: _cat == k, onTap: () => setState(() => _cat = k)),
              const SizedBox(width: 8),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<Reward>>(
          future: _rewards,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(40), child: Spinner());
            if (snap.hasError) return Text('${snap.error}', style: const TextStyle(color: Color(0xFFB3261E)));
            final list = snap.data!.where((r) => _cat == 'all' || r.category == _cat).toList();
            if (list.isEmpty) return const Text('No rewards here yet.', style: muted);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 186),
              itemBuilder: (context, i) => _RewardCard(list[i], points: p.points, onGet: () => _confirm(list[i], p)),
            );
          },
        ),
      ]),
    );
  }
}

class _Ticket extends StatelessWidget {
  final Redemption r;
  const _Ticket(this.r);
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 172,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Pill(Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle_outline, size: 15), SizedBox(width: 4), Text('Ready to use')]),
                    bg: C.greenSoft, fg: C.green, padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                const SizedBox(height: 12),
                Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                Text(r.partner, style: muted),
                const Spacer(),
                Text(r.code, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ]),
            ),
          ),
          SizedBox(width: 2, child: CustomPaint(painter: _DashPainter())),
          SizedBox(
            width: 132,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              QrImageView(data: r.code, size: 88, padding: EdgeInsets.zero),
              const SizedBox(height: 8),
              const Text('Scan at\nthe counter', textAlign: TextAlign.center, style: small),
            ]),
          ),
        ]),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.line
      ..strokeWidth = 2;
    for (double y = 10; y < size.height - 10; y += 9) {
      canvas.drawLine(Offset(1, y), Offset(1, y + 5), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RewardCard extends StatelessWidget {
  final Reward r;
  final int points;
  final VoidCallback onGet;
  const _RewardCard(this.r, {required this.points, required this.onGet});
  @override
  Widget build(BuildContext context) {
    final short = r.cost - points;
    final locked = short > 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 62,
          decoration: BoxDecoration(color: Color(r.tint), borderRadius: BorderRadius.circular(14)),
          child: Stack(children: [
            Center(child: Icon(rewardIcon(r.icon), color: locked ? const Color(0xFF888888) : C.forest)),
            if (locked) const Positioned(top: 8, right: 8, child: Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFF888888))),
          ]),
        ),
        const SizedBox(height: 10),
        Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(r.partner, style: small, maxLines: 1, overflow: TextOverflow.ellipsis),
        const Spacer(),
        Row(children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: locked ? const Color(0xFFCCCCCC) : C.sun, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(fmt(r.cost), style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          if (locked)
            Text('${fmt(short)} to go', style: const TextStyle(color: C.ink2, fontSize: 11, fontWeight: FontWeight.w600))
          else
            SizedBox(
              height: 30,
              child: FilledButton(
                onPressed: onGet,
                style: FilledButton.styleFrom(backgroundColor: C.forest, padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 13)),
                child: const Text('Get'),
              ),
            ),
        ]),
      ]),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  final Reward reward;
  final int points;
  const _ConfirmSheet({required this.reward, required this.points});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Get ${reward.title}?', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text("This uses ${fmt(reward.cost)} of your ${fmt(points)} points. You'll get a code to show at ${reward.partner}.", style: muted),
        const SizedBox(height: 18),
        Btn('Spend ${fmt(reward.cost)} pts', onPressed: () => Navigator.pop(context, true)),
        Btn('Not now', kind: BtnKind.plain, height: 44, onPressed: () => Navigator.pop(context, false)),
      ]);
}

class _CodeSheet extends StatelessWidget {
  final List<Redemption> reds;
  const _CodeSheet(this.reds);
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: SingleChildScrollView(
          child: Column(children: [
            for (final r in reds)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(children: [
                  const Pill(Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle_outline, size: 15), SizedBox(width: 4), Text('Ready to use')]),
                      bg: C.greenSoft, fg: C.green),
                  const SizedBox(height: 10),
                  Text(r.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  Text(r.partner, style: muted),
                  const SizedBox(height: 16),
                  QrImageView(data: r.code, size: 200, padding: EdgeInsets.zero),
                  const SizedBox(height: 16),
                  Text(r.code, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 2)),
                  const SizedBox(height: 6),
                  const Text('Show this at the counter.', style: small),
                ]),
              ),
          ]),
        ),
      );
}
