import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/seed_data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'ranks_screen.dart';
import 'rewards_screen.dart';
import 'scan_screen.dart';
import 'success_screen.dart';

/// Main app: four tabs plus the raised Scan button in the middle.
class Shell extends StatefulWidget {
  const Shell({super.key});

  static void openScan(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const ScanScreen()));

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  @override
  void initState() {
    super.initState();
    // Screenshot mode only: open the scan or success screen directly.
    final s = context.read<AppState>();
    if (s.shot == 'scan' || s.shot == 'success') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final bin = seedBins.first;
        final route = s.shot == 'scan'
            ? MaterialPageRoute(builder: (_) => ScanScreen(bin: bin))
            : MaterialPageRoute(builder: (_) => SuccessScreen(result: scoreDrop(s.profile!, bin, items: 3, photo: false), bin: bin));
        Navigator.of(context).push(route);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    const pages = [HomeScreen(), MapScreen(), RanksScreen(), RewardsScreen()];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: PopScope(
        canPop: s.tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) s.setTab(0);
        },
        child: Scaffold(
          body: IndexedStack(index: s.tab, children: pages),
          bottomNavigationBar: _TabBar(tab: s.tab, onTab: s.setTab, onScan: () => Shell.openScan(context)),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onScan;
  const _TabBar({required this.tab, required this.onTab, required this.onScan});

  Widget _item(int i, IconData icon, IconData iconOn, String label) {
    final on = tab == i;
    return Expanded(
      child: InkWell(
        onTap: () => onTab(i),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 28, height: 3, decoration: BoxDecoration(color: on ? C.forest : Colors.transparent, borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 8),
          Icon(on ? iconOn : icon, color: on ? C.ink : C.ink3, size: 25),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 12, color: on ? C.ink : C.ink3, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.line))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 6),
      child: SizedBox(
        height: 64,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _item(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
          _item(1, Icons.map_outlined, Icons.map_rounded, 'Map'),
          Expanded(
            child: GestureDetector(
              onTap: onScan,
              child: OverflowBox(
                maxHeight: 110,
                alignment: Alignment.bottomCenter,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: C.forest,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: const [BoxShadow(color: Color(0x4D163F2C), blurRadius: 12, offset: Offset(0, 4))],
                    ),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: C.sun, size: 28),
                  ),
                  const SizedBox(height: 3),
                  const Text('Scan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                ]),
              ),
            ),
          ),
          _item(2, Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Ranks'),
          _item(3, Icons.card_giftcard_outlined, Icons.card_giftcard_rounded, 'Rewards'),
        ]),
      ),
    );
  }
}
