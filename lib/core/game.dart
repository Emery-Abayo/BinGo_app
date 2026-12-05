// Game rules: scoring, levels, streaks and weeks. Pure Dart, shared by the Firebase and demo backends.
import 'dart:math';

class BinMaterial {
  final String id;
  final String label;
  final int perItem;
  final int color;
  const BinMaterial(this.id, this.label, this.perItem, this.color);
}

const materials = <String, BinMaterial>{
  'plastic': BinMaterial('plastic', 'Plastic', 5, 0xFF2F6BE0),
  'paper': BinMaterial('paper', 'Paper', 4, 0xFFB47A3C),
  'glass': BinMaterial('glass', 'Glass', 6, 0xFF2E9E6E),
};

const maxItems = 5;
const photoBonus = 2;
const streakBonus = 5;
const chestSize = 5;
const chestBonus = 25;
const reportBonus = 10;
const dropCooldown = Duration(minutes: 10);
const maxDropsPerDay = 12;
const maxBinDistanceM = 80.0;

/// Level L starts at 75·L·(L−1) lifetime points: L2=150, L3=450, L4=900, L5=1500 …
int levelStart(int l) => 75 * l * (l - 1);

class LevelInfo {
  final int level;
  final int toNext;
  final double progress;
  const LevelInfo(this.level, this.toNext, this.progress);
}

LevelInfo levelInfo(int lifetime) {
  var l = 1;
  while (levelStart(l + 1) <= lifetime) {
    l++;
  }
  final start = levelStart(l), next = levelStart(l + 1);
  return LevelInfo(l, next - lifetime, (lifetime - start) / (next - start));
}

String _p(int n) => n.toString().padLeft(2, '0');
String dayId([DateTime? d]) {
  d ??= DateTime.now();
  return '${d.year}-${_p(d.month)}-${_p(d.day)}';
}

String monthId([DateTime? d]) {
  d ??= DateTime.now();
  return '${d.year}-${_p(d.month)}';
}

DateTime weekStart([DateTime? d]) {
  d ??= DateTime.now();
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1)); // Monday
}

String weekId([DateTime? d]) => 'w${dayId(weekStart(d))}';

String weekEndsIn([DateTime? now]) {
  now ??= DateTime.now();
  final end = weekStart(now).add(const Duration(days: 7));
  final left = end.difference(now);
  return left.inDays > 0 ? '${left.inDays}d ${left.inHours % 24}h' : '${left.inHours}h ${left.inMinutes % 60}m';
}

int monthDaysLeft([DateTime? now]) {
  now ??= DateTime.now();
  final end = DateTime(now.year, now.month + 1, 1);
  return (end.difference(now).inHours / 24).ceil();
}

String _yesterday(DateTime now) => dayId(now.subtract(const Duration(days: 1)));

/// A player's profile as stored in `users/{uid}`.
class Profile {
  final String id;
  final Map<String, dynamic> raw;
  Profile(this.id, this.raw);

  String get name => (raw['name'] ?? '') as String;
  String get neighbourhood => (raw['neighbourhood'] ?? '') as String;
  String? get school => raw['school'] as String?;
  int _i(String k) => (raw[k] as num?)?.toInt() ?? 0;
  int get points => _i('points');
  int get lifetimePoints => _i('lifetimePoints');
  int get totalDrops => _i('totalDrops');
  int get bestStreak => _i('bestStreak');

  // Counters that reset each day / week / month are read through these, so stale values show as 0.
  bool get droppedToday => raw['lastDropDay'] == dayId();
  int get todayPoints => raw['todayDay'] == dayId() ? _i('todayPoints') : 0;
  int get todayDrops => raw['todayDay'] == dayId() ? _i('todayDrops') : 0;
  int get weekPoints => raw['weekId'] == weekId() ? _i('weekPoints') : 0;
  int get chestDrops => raw['chestWeekId'] == weekId() ? _i('chestDrops') : 0;
  int get monthDrops => raw['monthId'] == monthId() ? _i('monthDrops') : 0;
  int get streak {
    final last = raw['lastDropDay'];
    final now = DateTime.now();
    return (last == dayId(now) || last == _yesterday(now)) ? _i('streak') : 0;
  }
}

class ScoreLine {
  final String label;
  final int pts;
  const ScoreLine(this.label, this.pts);
  Map<String, dynamic> toMap() => {'label': label, 'pts': pts};
}

class DropResult {
  final int points, items, streak, chestDrops, newBalance;
  final bool chestOpened;
  final List<ScoreLine> lines;
  final Map<String, dynamic> patch;
  const DropResult({
    required this.points,
    required this.items,
    required this.streak,
    required this.chestDrops,
    required this.chestOpened,
    required this.lines,
    required this.patch,
    required this.newBalance,
  });
}

class GameException implements Exception {
  final String message;
  GameException(this.message);
  @override
  String toString() => message;
}

/// Works out what a drop is worth and the profile fields to write. Throws [GameException] if not allowed.
DropResult scoreDrop(Profile u, Bin bin, {required int items, required bool photo, DateTime? lastDropAt}) {
  final now = DateTime.now();
  if (items < 1 || items > maxItems) throw GameException('You can log 1 to $maxItems items per drop.');
  final mat = materials[bin.material];
  if (mat == null) throw GameException('This bin has no material set.');
  if (u.todayDrops >= maxDropsPerDay) throw GameException('Daily drop limit reached. Come back tomorrow!');
  if (u.raw['lastDropBin'] == bin.id && lastDropAt != null && now.difference(lastDropAt) < dropCooldown) {
    throw GameException('You just used this bin. Try again in a few minutes.');
  }

  final today = dayId(now);
  final firstToday = !u.droppedToday;
  final streak = firstToday ? u.streak + 1 : u.streak;
  final lines = <ScoreLine>[ScoreLine('${mat.label}, $items item${items > 1 ? 's' : ''}', items * mat.perItem)];
  if (firstToday && streak >= 2) lines.add(const ScoreLine('Streak bonus', streakBonus));
  if (photo) lines.add(const ScoreLine('Photo bonus', photoBonus));
  final chestDrops = min(u.chestDrops + 1, chestSize);
  final chestOpened = u.chestDrops < chestSize && chestDrops == chestSize;
  if (chestOpened) lines.add(const ScoreLine('Weekly chest', chestBonus));
  final points = lines.fold<int>(0, (s, l) => s + l.pts);

  final patch = <String, dynamic>{
    'points': u.points + points,
    'lifetimePoints': u.lifetimePoints + points,
    'weekId': weekId(now),
    'weekPoints': u.weekPoints + points,
    'todayDay': today,
    'todayPoints': u.todayPoints + points,
    'todayDrops': u.todayDrops + 1,
    'streak': streak,
    'bestStreak': max(u.bestStreak, streak),
    'lastDropDay': today,
    'lastDropBin': bin.id,
    'chestWeekId': weekId(now),
    'chestDrops': chestDrops,
    'monthId': monthId(now),
    'monthDrops': u.monthDrops + items,
    'totalDrops': u.totalDrops + 1,
  };
  return DropResult(
    points: points,
    items: items,
    streak: streak,
    chestDrops: chestDrops,
    chestOpened: chestOpened,
    lines: lines,
    patch: patch,
    newBalance: u.points + points,
  );
}

class Bin {
  final String id;
  final int number;
  final String name, material, hours, neighbourhood, status;
  final double lat, lng, fill;
  final int reportCount;
  final DateTime? lastEmptiedAt;
  const Bin({
    required this.id,
    required this.number,
    required this.name,
    required this.material,
    required this.lat,
    required this.lng,
    this.hours = '',
    this.neighbourhood = '',
    this.fill = 0,
    this.status = 'ok',
    this.reportCount = 0,
    this.lastEmptiedAt,
  });

  Bin copyWith({int? reportCount}) => Bin(
        id: id, number: number, name: name, material: material, lat: lat, lng: lng, hours: hours,
        neighbourhood: neighbourhood, fill: fill, status: status,
        reportCount: reportCount ?? this.reportCount, lastEmptiedAt: lastEmptiedAt,
      );

  Map<String, dynamic> toMap() => {
        'number': number, 'name': name, 'material': material, 'lat': lat, 'lng': lng, 'hours': hours,
        'neighbourhood': neighbourhood, 'fill': fill, 'status': status,
      };
}

class Group {
  final String id, type, name;
  final int weekPoints;
  final String? weekIdValue;
  const Group(this.id, this.type, this.name, {this.weekPoints = 0, this.weekIdValue});
}

class Reward {
  final String id, title, partner, category, icon;
  final int cost, tint;
  const Reward(this.id, this.title, this.partner, this.category, this.cost, this.icon, this.tint);
}

class Redemption {
  final String id, rewardId, title, partner, code, status;
  final int cost;
  const Redemption(this.id, this.rewardId, this.title, this.partner, this.cost, this.code, this.status);
}

class Goal {
  final String title;
  final int target, count;
  const Goal(this.title, this.target, this.count);
}

class RankRow {
  final String id, name, sub;
  final int weekPoints;
  const RankRow(this.id, this.name, this.sub, this.weekPoints);
}

class Board {
  final List<RankRow> rows;
  final int? myRank;
  final int myPoints;
  final String? myName;
  final RankRow? above;
  const Board(this.rows, {this.myRank, this.myPoints = 0, this.myName, this.above});
}

double distanceM(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double x) => x * pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final h = pow(sin(dLat / 2), 2) + cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(dLng / 2), 2);
  return 2 * r * asin(sqrt(h));
}

String formatDistance(double m) => m < 1000 ? '${(m / 10).round() * 10} m away' : '${(m / 1000).toStringAsFixed(1)} km away';

/// Bin QR codes contain "BINGO:BIN42" (or just "BIN42" / "42"). Returns "BIN42" or null.
String? parseBinCode(String? raw) {
  if (raw == null) return null;
  final m = RegExp(r'(?:BINGO:)?(?:BIN[-\s]?)?(\d{1,6})$').firstMatch(raw.trim().toUpperCase());
  return m == null ? null : 'BIN${int.parse(m.group(1)!)}';
}

String redemptionCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return 'BG-${List.generate(4, (_) => chars[r.nextInt(chars.length)]).join()}';
}

String fmt(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0 && s[i - 1] != '-') b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String firstName(String name) => name.trim().isEmpty ? 'there' : name.trim().split(RegExp(r'\s+')).first;
String initials(String name) => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
String shortName(String name) {
  final p = name.trim().split(RegExp(r'\s+'));
  return p.length > 1 ? '${p.first} ${p.last[0]}.' : (p.first.isEmpty ? 'Someone' : p.first);
}
