import 'package:bingo/core/game.dart';
import 'package:bingo/core/seed_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final plasticBin = seedBins.firstWhere((b) => b.id == 'BIN42');

  Profile profile(Map<String, dynamic> extra) => Profile('u1', {
        'name': 'Grace Mukamana',
        'neighbourhood': 'green-hill',
        'points': 100,
        'lifetimePoints': 100,
        ...extra,
      });

  group('levels', () {
    test('level thresholds', () {
      expect(levelInfo(0).level, 1);
      expect(levelInfo(150).level, 2);
      expect(levelInfo(1420).level, 4);
      expect(levelInfo(1420).toNext, 80);
    });
  });

  group('bin codes', () {
    test('reads QR contents and typed numbers', () {
      expect(parseBinCode('BINGO:BIN42'), 'BIN42');
      expect(parseBinCode('bin 7'), 'BIN7');
      expect(parseBinCode('042'), 'BIN42');
      expect(parseBinCode('hello'), isNull);
    });
  });

  group('scoring', () {
    test('plastic items earn 5 each', () {
      final r = scoreDrop(profile({}), plasticBin, items: 3, photo: false);
      expect(r.points, 15);
      expect(r.newBalance, 115);
      expect(r.streak, 1);
    });

    test('streak bonus on the first drop of a new day', () {
      final yesterday = dayId(DateTime.now().subtract(const Duration(days: 1)));
      final r = scoreDrop(profile({'streak': 8, 'lastDropDay': yesterday}), plasticBin, items: 3, photo: false);
      expect(r.streak, 9);
      expect(r.points, 20);
    });

    test('photo bonus and weekly chest', () {
      final r = scoreDrop(profile({'chestWeekId': weekId(), 'chestDrops': 4}), plasticBin, items: 1, photo: true);
      expect(r.chestOpened, isTrue);
      expect(r.points, 5 + photoBonus + chestBonus);
    });

    test('rejects too many items', () {
      expect(() => scoreDrop(profile({}), plasticBin, items: 6, photo: false), throwsA(isA<GameException>()));
    });
  });

  test('number formatting', () {
    expect(fmt(1420), '1,420');
    expect(fmt(10000), '10,000');
    expect(fmt(5), '5');
  });
}
