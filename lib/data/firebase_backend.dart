import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../core/game.dart';
import 'backend.dart';

/// Real backend: Firebase Auth (phone + Google), Cloud Firestore, Firebase Storage.
class FirebaseBackend implements Backend {
  @override
  bool get isDemo => false;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  String get _uid => _auth.currentUser!.uid;
  List<Group>? _groupCache;

  Exception _friendly(Object e) {
    if (e is GameException) return e;
    final code = e is FirebaseException ? e.code : '';
    const map = {
      'invalid-verification-code': 'That code is not right. Check the SMS and try again.',
      'invalid-phone-number': 'That phone number does not look right. Include the country code.',
      'too-many-requests': 'Too many tries. Please wait a bit and try again.',
      'session-expired': 'That code has expired. Ask for a new one.',
      'permission-denied': 'The server refused that. Try again, or update the app.',
      'unavailable': 'No connection. Check your internet and try again.',
      'network-request-failed': 'No connection. Check your internet and try again.',
    };
    return GameException(map[code] ?? (e is FirebaseException ? (e.message ?? 'Something went wrong.') : '$e'));
  }

  // ── Sign-in ────────────────────────────────────────────────
  @override
  Stream<AuthUser?> authChanges() =>
      _auth.authStateChanges().map((u) => u == null ? null : AuthUser(u.uid, name: u.displayName));

  String? _verificationId;

  @override
  Future<bool> startPhone(String phoneNumber) {
    final done = Completer<bool>();
    _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (cred) async {
        // Android read the SMS by itself.
        try {
          await _auth.signInWithCredential(cred);
          if (!done.isCompleted) done.complete(false);
        } catch (e) {
          if (!done.isCompleted) done.completeError(_friendly(e));
        }
      },
      verificationFailed: (e) {
        if (!done.isCompleted) done.completeError(_friendly(e));
      },
      codeSent: (id, _) {
        _verificationId = id;
        if (!done.isCompleted) done.complete(true);
      },
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
    return done.future;
  }

  @override
  Future<void> confirmCode(String code) async {
    try {
      await _auth.signInWithCredential(PhoneAuthProvider.credential(verificationId: _verificationId!, smsCode: code));
    } catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _auth.signInWithProvider(GoogleAuthProvider());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'web-context-canceled' || e.code == 'canceled') return;
      throw _friendly(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  // ── Profile ────────────────────────────────────────────────
  @override
  Future<List<Group>> groups() async {
    if (_groupCache != null) return _groupCache!;
    final s = await _db.collection('groups').get();
    return _groupCache = [for (final d in s.docs) Group(d.id, d['type'] as String, d['name'] as String)];
  }

  @override
  Stream<Profile?> profile(String uid) =>
      _db.doc('users/$uid').snapshots().map((s) => s.exists ? Profile(s.id, s.data()!) : null);

  @override
  Future<void> createProfile({required String name, required String neighbourhood, String? school}) async {
    try {
      await _db.doc('users/$_uid').set({
        'name': name.trim(), 'neighbourhood': neighbourhood, 'school': school,
        'points': 0, 'lifetimePoints': 0, 'weekId': weekId(), 'weekPoints': 0,
        'streak': 0, 'bestStreak': 0, 'totalDrops': 0, 'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw _friendly(e);
    }
  }

  // ── Bins & drops ───────────────────────────────────────────
  Bin _bin(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    double n(String k) => (m[k] as num?)?.toDouble() ?? 0;
    return Bin(
      id: d.id,
      number: (m['number'] as num?)?.toInt() ?? 0,
      name: m['name'] as String? ?? d.id,
      material: m['material'] as String? ?? 'plastic',
      lat: n('lat'),
      lng: n('lng'),
      hours: m['hours'] as String? ?? '',
      neighbourhood: m['neighbourhood'] as String? ?? '',
      fill: n('fill'),
      status: m['status'] as String? ?? 'ok',
      reportCount: (m['reportCount'] as num?)?.toInt() ?? 0,
      lastEmptiedAt: (m['lastEmptiedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<List<Bin>> bins() async {
    try {
      final s = await _db.collection('bins').get();
      return s.docs.map(_bin).toList();
    } catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<Bin?> bin(String id) async {
    try {
      final s = await _db.doc('bins/$id').get();
      return s.exists ? _bin(s) : null;
    } catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<DropResult> logDrop({required Bin bin, required int items, Uint8List? photo}) async {
    final userRef = _db.doc('users/$_uid');
    final dropRef = _db.collection('drops').doc();
    final goalRef = _db.doc('goals/current');
    final wk = weekId();
    try {
      final result = await _db.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) throw GameException('Finish setting up your profile first.');
        final user = Profile(userSnap.id, userSnap.data()!);
        final groupRefs = [user.neighbourhood, user.school]
            .whereType<String>()
            .where((g) => g.isNotEmpty)
            .map((g) => _db.doc('groups/$g'))
            .toList();
        final groupSnaps = [for (final r in groupRefs) await tx.get(r)];
        final goalSnap = await tx.get(goalRef);

        final r = scoreDrop(user, bin,
            items: items, photo: photo != null, lastDropAt: (user.raw['lastDropAt'] as Timestamp?)?.toDate());
        tx.set(dropRef, {
          'uid': _uid, 'binId': bin.id, 'binName': bin.name, 'material': bin.material, 'items': r.items,
          'points': r.points, 'lines': r.lines.map((l) => l.toMap()).toList(), 'hasPhoto': photo != null,
          'day': dayId(), 'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(userRef, {...r.patch, 'lastDropAt': FieldValue.serverTimestamp(), 'lastDropId': dropRef.id});
        for (var i = 0; i < groupRefs.length; i++) {
          final g = groupSnaps[i];
          if (!g.exists) continue;
          tx.update(groupRefs[i], g.data()!['weekId'] == wk
              ? {'weekPoints': FieldValue.increment(r.points)}
              : {'weekId': wk, 'weekPoints': r.points});
        }
        if (goalSnap.exists) tx.update(goalRef, {'count': FieldValue.increment(r.items)});
        return r;
      });
      if (photo != null) unawaited(_uploadPhoto(dropRef.id, photo));
      return result;
    } catch (e) {
      throw _friendly(e);
    }
  }

  Future<void> _uploadPhoto(String dropId, Uint8List bytes) async {
    try {
      final ref = FirebaseStorage.instance.ref('drops/$_uid/$dropId.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      await _db.doc('drops/$dropId').update({'photoUrl': await ref.getDownloadURL()});
    } catch (_) {
      // Storage needs the Blaze plan. Without it the drop still counts, just without the photo.
    }
  }

  @override
  Future<void> reportFull(String binId) async {
    final reportRef = _db.doc('reports/${binId}_${_uid}_${dayId()}');
    try {
      await _db.runTransaction((tx) async {
        if ((await tx.get(reportRef)).exists) throw GameException('You already reported this bin today. Thanks!');
        tx.set(reportRef, {'binId': binId, 'uid': _uid, 'day': dayId(), 'confirmed': false, 'createdAt': FieldValue.serverTimestamp()});
        tx.update(_db.doc('bins/$binId'), {'reportCount': FieldValue.increment(1)});
      });
    } catch (e) {
      throw _friendly(e);
    }
  }

  // ── Goal & ranks ───────────────────────────────────────────
  @override
  Stream<Goal?> goal() => _db.doc('goals/current').snapshots().map((s) {
        final m = s.data();
        return m == null ? null : Goal(m['title'] as String? ?? '', (m['target'] as num?)?.toInt() ?? 1, (m['count'] as num?)?.toInt() ?? 0);
      });

  @override
  Future<Board> leaderboard(String kind, Profile me) async {
    final wk = weekId();
    try {
      final gs = await groups();
      String gName(String? id) => gs.where((g) => g.id == id).map((g) => g.name).firstOrNull ?? '';

      if (kind == 'people') {
        final users = _db.collection('users');
        final s = await users.where('weekId', isEqualTo: wk).orderBy('weekPoints', descending: true).limit(25).get();
        final rows = [
          for (final d in s.docs)
            RankRow(d.id, d['name'] as String? ?? '', gName(d.data()['neighbourhood'] as String?), (d['weekPoints'] as num).toInt()),
        ];
        final mine = me.weekPoints;
        var rank = rows.indexWhere((r) => r.id == _uid) + 1;
        if (rank == 0) {
          final c = await users.where('weekId', isEqualTo: wk).where('weekPoints', isGreaterThan: mine).count().get();
          rank = (c.count ?? 0) + 1;
        }
        RankRow? above = rank > 1 && rank - 2 < rows.length ? rows[rank - 2] : null;
        if (rank > 1 && above == null) {
          final a = await users.where('weekId', isEqualTo: wk).where('weekPoints', isGreaterThan: mine).orderBy('weekPoints').limit(1).get();
          if (a.docs.isNotEmpty) {
            final d = a.docs.first;
            above = RankRow(d.id, d['name'] as String? ?? '', '', (d['weekPoints'] as num).toInt());
          }
        }
        return Board(rows, myRank: rank, myPoints: mine, myName: me.name, above: above);
      }

      final type = kind == 'schools' ? 'school' : 'neighbourhood';
      final s = await _db.collection('groups').where('type', isEqualTo: type).where('weekId', isEqualTo: wk)
          .orderBy('weekPoints', descending: true).limit(25).get();
      final rows = [
        for (final d in s.docs)
          RankRow(d.id, d['name'] as String, type == 'school' ? 'School' : 'Neighbourhood', (d['weekPoints'] as num).toInt()),
      ];
      final mine = type == 'school' ? me.school : me.neighbourhood;
      if (mine == null || mine.isEmpty) return Board(rows);
      final idx = rows.indexWhere((r) => r.id == mine);
      return Board(rows,
          myRank: idx >= 0 ? idx + 1 : null,
          myPoints: idx >= 0 ? rows[idx].weekPoints : 0,
          myName: gName(mine),
          above: idx > 0 ? rows[idx - 1] : null);
    } catch (e) {
      throw _friendly(e);
    }
  }

  // ── Rewards ────────────────────────────────────────────────
  @override
  Future<List<Reward>> rewards() async {
    try {
      final s = await _db.collection('rewards').where('active', isEqualTo: true).get();
      final list = [
        for (final d in s.docs)
          Reward(d.id, d['title'] as String, d['partner'] as String, d['category'] as String,
              (d['cost'] as num).toInt(), d.data()['icon'] as String? ?? 'gift', (d.data()['tint'] as num?)?.toInt() ?? 0xFFEEEEEE),
      ]..sort((a, b) => a.cost.compareTo(b.cost));
      return list;
    } catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Stream<List<Redemption>> redemptions() => _db
      .collection('redemptions')
      .where('uid', isEqualTo: _uid)
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              Redemption(d.id, d['rewardId'] as String, d['title'] as String, d['partner'] as String,
                  (d['cost'] as num).toInt(), d['code'] as String, d['status'] as String),
          ]);

  @override
  Future<Redemption> redeem(Reward reward) async {
    final userRef = _db.doc('users/$_uid');
    final redRef = _db.collection('redemptions').doc();
    try {
      return await _db.runTransaction((tx) async {
        final u = Profile(_uid, (await tx.get(userRef)).data()!);
        if (u.points < reward.cost) throw GameException('Not enough points yet.');
        final code = redemptionCode();
        tx.set(redRef, {
          'uid': _uid, 'rewardId': reward.id, 'title': reward.title, 'partner': reward.partner,
          'cost': reward.cost, 'code': code, 'status': 'ready', 'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(userRef, {'points': u.points - reward.cost, 'lastRedemptionId': redRef.id});
        return Redemption(redRef.id, reward.id, reward.title, reward.partner, reward.cost, code, 'ready');
      });
    } catch (e) {
      throw _friendly(e);
    }
  }
}
