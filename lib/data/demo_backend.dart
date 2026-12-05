import 'dart:async';
import 'dart:typed_data';
import '../core/game.dart';
import '../core/seed_data.dart';
import 'backend.dart';

/// Sample data kept in memory. Runs when Firebase isn't set up, so the app can be tried right away.
class DemoBackend implements Backend {
  @override
  bool get isDemo => true;

  final _auth = StreamController<AuthUser?>.broadcast();
  final _profileCtl = StreamController<Profile?>.broadcast();
  final _goalCtl = StreamController<Goal?>.broadcast();
  final _redCtl = StreamController<List<Redemption>>.broadcast();

  AuthUser? _user;
  Map<String, dynamic>? _profile;
  DateTime? _lastDropAt;
  final _bins = [...seedBins];
  final _groupPoints = <String, int>{
    for (var i = 0; i < seedGroups.length; i++) seedGroups[i].id: 2400 - i * 290,
  };
  var _goal = seedGoal;
  final _reds = <Redemption>[];
  final _reports = <String>{};

  Future<void> _wait([int ms = 250]) => Future.delayed(Duration(milliseconds: ms));
  Profile? get _p => _profile == null ? null : Profile('demo', _profile!);
  void _emitProfile() => _profileCtl.add(_p);

  @override
  Stream<AuthUser?> authChanges() async* {
    yield _user;
    yield* _auth.stream;
  }

  @override
  Future<bool> startPhone(String phoneNumber) async {
    await _wait();
    return true;
  }

  @override
  Future<void> confirmCode(String code) async {
    await _wait();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) throw GameException('Demo mode: enter any 6 digits.');
    _auth.add(_user = const AuthUser('demo'));
  }

  @override
  Future<void> signInWithGoogle() async {
    await _wait();
    _auth.add(_user = const AuthUser('demo'));
  }

  @override
  Future<void> signOut() async {
    _profile = null;
    _auth.add(_user = null);
  }

  @override
  Future<List<Group>> groups() async => seedGroups;

  @override
  Stream<Profile?> profile(String uid) async* {
    yield _p;
    yield* _profileCtl.stream;
  }

  @override
  Future<void> createProfile({required String name, required String neighbourhood, String? school}) async {
    await _wait();
    // Start with some history so every screen has something to show.
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    _profile = {
      'name': name.trim(), 'neighbourhood': neighbourhood, 'school': school,
      'points': 1420, 'lifetimePoints': 1420, 'weekId': weekId(), 'weekPoints': 310,
      'streak': 8, 'bestStreak': 8, 'lastDropDay': dayId(yesterday),
      'chestWeekId': weekId(), 'chestDrops': 3, 'monthId': monthId(), 'monthDrops': 34,
      'todayDay': dayId(), 'todayPoints': 20, 'todayDrops': 0, 'totalDrops': 96,
    };
    _emitProfile();
  }

  @override
  Future<List<Bin>> bins() async {
    await _wait(150);
    return List.of(_bins);
  }

  @override
  Future<Bin?> bin(String id) async {
    await _wait(150);
    for (final b in _bins) {
      if (b.id == id) return b;
    }
    return null;
  }

  @override
  Future<DropResult> logDrop({required Bin bin, required int items, Uint8List? photo}) async {
    await _wait(400);
    final before = _p!;
    final r = scoreDrop(before, bin, items: items, photo: photo != null, lastDropAt: _lastDropAt);
    _profile!.addAll(r.patch);
    _lastDropAt = DateTime.now();
    for (final g in [before.neighbourhood, before.school]) {
      if (g != null && _groupPoints.containsKey(g)) _groupPoints[g] = _groupPoints[g]! + r.points;
    }
    _goal = Goal(_goal.title, _goal.target, _goal.count + r.items);
    _goalCtl.add(_goal);
    _emitProfile();
    return r;
  }

  @override
  Future<void> reportFull(String binId) async {
    await _wait();
    final key = '${binId}_${dayId()}';
    if (_reports.contains(key)) throw GameException('You already reported this bin today. Thanks!');
    _reports.add(key);
    final i = _bins.indexWhere((b) => b.id == binId);
    _bins[i] = _bins[i].copyWith(reportCount: _bins[i].reportCount + 1);
  }

  @override
  Stream<Goal?> goal() async* {
    yield _goal;
    yield* _goalCtl.stream;
  }

  String _groupName(String? id) => seedGroups.firstWhere((g) => g.id == id, orElse: () => const Group('', '', '')).name;

  @override
  Future<Board> leaderboard(String kind, Profile me) async {
    await _wait(200);
    if (kind == 'people') {
      final rows = [
        for (var i = 0; i < demoPlayers.length; i++)
          RankRow('p$i', demoPlayers[i].$1, _groupName(demoPlayers[i].$2), demoPlayers[i].$3),
        RankRow('demo', me.name, _groupName(me.neighbourhood), me.weekPoints),
      ]..sort((a, b) => b.weekPoints.compareTo(a.weekPoints));
      final idx = rows.indexWhere((r) => r.id == 'demo');
      return Board(rows, myRank: idx + 1, myPoints: me.weekPoints, myName: me.name, above: idx > 0 ? rows[idx - 1] : null);
    }
    final type = kind == 'schools' ? 'school' : 'neighbourhood';
    final rows = [
      for (final g in seedGroups.where((g) => g.type == type))
        RankRow(g.id, g.name, type == 'school' ? 'School' : 'Neighbourhood', _groupPoints[g.id] ?? 0),
    ]..sort((a, b) => b.weekPoints.compareTo(a.weekPoints));
    final mine = type == 'school' ? me.school : me.neighbourhood;
    final idx = rows.indexWhere((r) => r.id == mine);
    if (idx < 0) return Board(rows);
    return Board(rows, myRank: idx + 1, myPoints: rows[idx].weekPoints, myName: rows[idx].name, above: idx > 0 ? rows[idx - 1] : null);
  }

  /// Used by the screenshot workflow: opens the demo straight on a given screen.
  Future<void> prepareScreenshot(String shot) async {
    if (shot == 'onboarding') return;
    await signInWithGoogle();
    if (shot == 'setup') return;
    await createProfile(name: 'Grace Mukamana', neighbourhood: 'green-hill');
    if (shot == 'rewards') await redeem(seedRewards.first);
  }

  @override
  Future<List<Reward>> rewards() async => seedRewards;

  @override
  Stream<List<Redemption>> redemptions() async* {
    yield _reds.reversed.toList();
    yield* _redCtl.stream;
  }

  @override
  Future<Redemption> redeem(Reward reward) async {
    await _wait();
    if (_p!.points < reward.cost) throw GameException('Not enough points yet.');
    final red = Redemption('r${DateTime.now().millisecondsSinceEpoch}', reward.id, reward.title, reward.partner, reward.cost, redemptionCode(), 'ready');
    _profile!['points'] = _p!.points - reward.cost;
    _reds.add(red);
    _redCtl.add(_reds.reversed.toList());
    _emitProfile();
    return red;
  }
}
