// What the app needs from a backend. Two implementations:
//   FirebaseBackend: real accounts and data (Firebase Auth + Cloud Firestore + Storage)
//   DemoBackend:     sample data on the phone, used when Firebase isn't configured yet
import 'dart:typed_data';
import '../core/game.dart';

class AuthUser {
  final String uid;
  final String? name;
  const AuthUser(this.uid, {this.name});
}

abstract class Backend {
  bool get isDemo;

  Stream<AuthUser?> authChanges();
  /// Sends the SMS. Returns true when a code must be typed, false if Android verified the number by itself.
  Future<bool> startPhone(String phoneNumber);
  Future<void> confirmCode(String code);
  Future<void> signInWithGoogle();
  Future<void> signOut();

  Future<List<Group>> groups();
  Stream<Profile?> profile(String uid);
  Future<void> createProfile({required String name, required String neighbourhood, String? school});

  Future<List<Bin>> bins();
  Future<Bin?> bin(String id);
  Future<DropResult> logDrop({required Bin bin, required int items, Uint8List? photo});
  Future<void> reportFull(String binId);

  Stream<Goal?> goal();
  /// kind: 'people', 'neighbourhoods' or 'schools'
  Future<Board> leaderboard(String kind, Profile me);

  Future<List<Reward>> rewards();
  Stream<List<Redemption>> redemptions();
  Future<Redemption> redeem(Reward reward);
}
