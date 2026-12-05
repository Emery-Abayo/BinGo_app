import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late final _name = TextEditingController(text: context.read<AppState>().user?.name ?? '');
  late final Future<List<Group>> _groups = context.read<AppState>().api.groups();
  String? _hood;
  String? _school;
  bool _busy = false;
  String? _err;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await context.read<AppState>().api.createProfile(name: _name.text, neighbourhood: _hood!, school: _school);
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.fromLTRB(0, 18, 0, 8), child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.ink2)));

  @override
  Widget build(BuildContext context) {
    final api = context.read<AppState>().api;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Group>>(
          future: _groups,
          builder: (context, snap) {
            final gs = snap.data ?? const <Group>[];
            final hoods = gs.where((g) => g.type == 'neighbourhood');
            final schools = gs.where((g) => g.type == 'school');
            return ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(20)),
                  child: const Logo(),
                ),
              ),
              const SizedBox(height: 22),
              const Text('Welcome!', style: h1),
              const SizedBox(height: 6),
              const Text('Tell us a bit about you so you show up on the ranks.', style: muted),
              _label('Your name'),
              TextField(
                controller: _name,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Grace Mukamana',
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line, width: 1.5)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.forest, width: 1.5)),
                ),
              ),
              _label('Your neighbourhood'),
              if (snap.connectionState != ConnectionState.done)
                const Spinner()
              else if (snap.hasError)
                Text('${snap.error}', style: const TextStyle(color: Color(0xFFB3261E)))
              else if (hoods.isEmpty)
                const Text('No neighbourhoods yet. Load the starter data (see README).', style: small)
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final g in hoods) Chip2(g.name, on: _hood == g.id, onTap: () => setState(() => _hood = g.id)),
                ]),
              if (schools.isNotEmpty) ...[
                _label('Your school (optional)'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip2('None', on: _school == null, onTap: () => setState(() => _school = null)),
                  for (final g in schools) Chip2(g.name, on: _school == g.id, onTap: () => setState(() => _school = g.id)),
                ]),
              ],
              if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_err!, style: const TextStyle(color: Color(0xFFB3261E)))),
              const SizedBox(height: 28),
              Btn('Start recycling', busy: _busy, onPressed: _name.text.trim().length >= 2 && _hood != null ? _save : null),
              Btn('Sign out', kind: BtnKind.plain, height: 44, onPressed: api.signOut),
            ]);
          },
        ),
      ),
    );
  }
}
