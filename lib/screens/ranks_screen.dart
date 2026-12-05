import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class RanksScreen extends StatefulWidget {
  const RanksScreen({super.key});
  @override
  State<RanksScreen> createState() => _RanksScreenState();
}

class _RanksScreenState extends State<RanksScreen> {
  static const _tabs = [('people', 'People'), ('neighbourhoods', 'Neighbourhoods'), ('schools', 'Schools')];
  String _kind = 'people';
  Future<Board>? _board;
  int? _lastPoints;
  String _ends = weekEndsIn();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() => _ends = weekEndsIn()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _reload(Profile p) {
    _lastPoints = p.weekPoints;
    _board = context.read<AppState>().api.leaderboard(_kind, p);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppState>().profile!;
    if (_board == null || _lastPoints != p.weekPoints) _reload(p);
    final people = _kind == 'people';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: C.forest,
        onRefresh: () async {
          setState(() => _reload(p));
          await _board;
        },
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
          Row(children: [
            const Expanded(child: Text('Ranks', style: h1)),
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
              child: Row(children: [const Icon(Icons.schedule_rounded, size: 18), const SizedBox(width: 6), Text('Ends in $_ends', style: bold)]),
            ),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFE7E5DC), borderRadius: BorderRadius.circular(999)),
            child: Row(children: [
              for (final (k, l) in _tabs)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _kind = k;
                      _reload(p);
                    }),
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _kind == k ? C.forest : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                      child: FittedBox(
                        child: Text(l, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: _kind == k ? Colors.white : C.ink)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Points earned this week', style: small),
          FutureBuilder<Board>(
            future: _board,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(40), child: Spinner());
              if (snap.hasError) return Padding(padding: const EdgeInsets.only(top: 16), child: Text('${snap.error}', style: const TextStyle(color: Color(0xFFB3261E))));
              final b = snap.data!;
              if (b.rows.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Text('No points yet this week. Be the first!', style: muted));
              String label(RankRow r) => people ? shortName(r.name) : r.name;
              final myId = people ? null : (_kind == 'schools' ? p.school : p.neighbourhood);
              bool isMe(RankRow r) => people ? r.id == (context.read<AppState>().user?.uid ?? '') || (r.id == 'demo') : r.id == myId;
              final rest = [for (var i = 3; i < b.rows.length; i++) (i + 1, b.rows[i])].where((e) => !(isMe(e.$2) && b.myRank != null)).toList();
              return Column(children: [
                const SizedBox(height: 10),
                _Podium(rows: b.rows, label: label),
                if (b.myRank != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: C.sunSoft, border: Border.all(color: C.sun, width: 2), borderRadius: BorderRadius.circular(18)),
                    child: Row(children: [
                      Text('${b.myRank}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(width: 12),
                      Avatar(people ? p.name : (b.myName ?? ''), me: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(people ? 'You' : (b.myName ?? ''), style: bold),
                          Text(
                            b.above != null
                                ? '${fmt(b.above!.weekPoints - b.myPoints)} pts behind ${people ? firstName(b.above!.name) : b.above!.name}'
                                : 'Top of the board!',
                            style: small,
                          ),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${fmt(b.myPoints)} pts', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        const Text('this week', style: small),
                      ]),
                    ]),
                  ),
                ] else if (!people)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(myId == null ? "You haven't picked a school." : 'Your ${_kind == 'schools' ? 'school' : 'neighbourhood'} has no points yet this week.', style: small),
                  ),
                if (rest.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (var i = 0; i < rest.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: C.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(children: [
                            SizedBox(width: 22, child: Text('${rest[i].$1}', style: const TextStyle(color: C.ink2, fontWeight: FontWeight.w700))),
                            Avatar(rest[i].$2.name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(label(rest[i].$2), style: bold),
                                Text(rest[i].$2.sub, style: small),
                              ]),
                            ),
                            Text('${fmt(rest[i].$2.weekPoints)} pts', style: bold),
                          ]),
                        ),
                      ],
                    ]),
                  ),
                ],
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final List<RankRow> rows;
  final String Function(RankRow) label;
  const _Podium({required this.rows, required this.label});

  @override
  Widget build(BuildContext context) {
    const order = [1, 0, 2]; // 2nd, 1st, 3rd
    const heights = [76.0, 96.0, 70.0];
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(
          child: Column(children: [
            if (order[i] < rows.length) ...[
              Container(
                decoration: i == 1 ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.sun, width: 3)) : null,
                child: Avatar(rows[order[i]].name, size: i == 1 ? 56 : 48),
              ),
              const SizedBox(height: 8),
              Text(label(rows[order[i]]), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis),
              Text('${fmt(rows[order[i]].weekPoints)} pts', style: small),
            ],
            const SizedBox(height: 8),
            Container(
              height: heights[i],
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == 1 ? C.forest : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Text('${order[i] + 1}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: i == 1 ? C.sun : C.ink)),
            ),
          ]),
        ),
      ],
    ]);
  }
}
