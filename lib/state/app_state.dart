import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/game.dart';
import '../data/backend.dart';

/// App-wide state (Provider + ChangeNotifier): who is signed in and their live profile.
class AppState extends ChangeNotifier {
  final Backend api;

  /// Screenshot mode (web demo only): which screen to open, e.g. "home", "scan", "map".
  final String? shot;

  AppState(this.api, {this.shot}) {
    _authSub = api.authChanges().listen(_onAuth);
  }

  bool authKnown = false;
  AuthUser? user;
  bool profileKnown = false;
  Profile? profile;
  late int tab = switch (shot) { 'map' => 1, 'ranks' => 2, 'rewards' => 3, _ => 0 };

  StreamSubscription? _authSub, _profileSub;

  void _onAuth(AuthUser? u) {
    authKnown = true;
    if (u?.uid != user?.uid) {
      _profileSub?.cancel();
      profile = null;
      profileKnown = false;
      if (u != null) {
        _profileSub = api.profile(u.uid).listen((p) {
          profile = p;
          profileKnown = true;
          notifyListeners();
        }, onError: (_) {
          profileKnown = true;
          notifyListeners();
        });
      }
    }
    user = u;
    notifyListeners();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
