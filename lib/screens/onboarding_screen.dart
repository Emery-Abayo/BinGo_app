import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/backend.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

const defaultCountryCode = '+250';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().api.signInWithGoogle();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<AppState>().api;
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Column(children: [
          Expanded(
            flex: 52,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(color: C.forest, borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
              clipBehavior: Clip.antiAlias,
              padding: EdgeInsets.fromLTRB(24, top + 18, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Logo(),
                Expanded(child: Align(alignment: Alignment.bottomCenter, child: AspectRatio(aspectRatio: 360 / 250, child: CustomPaint(painter: _HeroBins())))),
              ]),
            ),
          ),
          Expanded(
            flex: 48,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Every drop\nearns points.', style: TextStyle(fontSize: 32, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                  const SizedBox(height: 12),
                  const Text('Scan the code on any BinGo bin, log what you dropped, and spend your points at local shops.',
                      style: TextStyle(color: C.ink2, fontSize: 15, height: 1.45)),
                  const Spacer(),
                  Btn('Continue with phone number', icon: Icons.phone_outlined, onPressed: () => sheet(context, _PhoneSheet(api: api))),
                  const SizedBox(height: 12),
                  Btn('Continue with Google', kind: BtnKind.outline, busy: _busy, onPressed: _google),
                  const SizedBox(height: 14),
                  const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.lock_outline, size: 15, color: C.ink2),
                    SizedBox(width: 6),
                    Text('We only check your location when you scan.', style: small),
                  ]),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PhoneSheet extends StatefulWidget {
  final Backend api;
  const _PhoneSheet({required this.api});
  @override
  State<_PhoneSheet> createState() => _PhoneSheetState();
}

class _PhoneSheetState extends State<_PhoneSheet> {
  final _cc = TextEditingController(text: defaultCountryCode);
  final _num = TextEditingController();
  final _code = TextEditingController();
  bool _codeStep = false, _busy = false;
  String? _err;

  String get _full => _cc.text.trim() + _num.text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0'), '');

  Future<void> _run(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _send() => _run(() async {
        final needsCode = await widget.api.startPhone(_full);
        if (!mounted) return;
        if (needsCode) {
          setState(() => _codeStep = true);
        } else {
          Navigator.pop(context);
        }
      });

  Future<void> _verify() => _run(() async {
        await widget.api.confirmCode(_code.text);
        if (mounted) Navigator.pop(context);
      });

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.forest, width: 1.5)),
      );

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_codeStep ? 'Enter the code' : 'Your phone number', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(
        _codeStep ? 'Sent to $_full.${widget.api.isDemo ? ' Demo mode: any 6 digits work.' : ''}' : "We'll text you a 6-digit code.",
        style: small,
      ),
      const SizedBox(height: 16),
      if (!_codeStep)
        Row(children: [
          SizedBox(width: 92, child: TextField(controller: _cc, keyboardType: TextInputType.phone, decoration: _dec('+250'), style: const TextStyle(fontSize: 17))),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _num,
              autofocus: true,
              keyboardType: TextInputType.phone,
              decoration: _dec('788 123 456'),
              style: const TextStyle(fontSize: 17),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ])
      else
        TextField(
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _dec('123456').copyWith(counterText: ''),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 6),
          onChanged: (_) => setState(() {}),
        ),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: const TextStyle(color: Color(0xFFB3261E)))),
      const SizedBox(height: 18),
      if (!_codeStep)
        Btn('Send code', busy: _busy, onPressed: _num.text.replaceAll(RegExp(r'\D'), '').length >= 6 ? _send : null)
      else ...[
        Btn('Verify', busy: _busy, onPressed: _code.text.length == 6 ? _verify : null),
        Btn('Use a different number', kind: BtnKind.plain, height: 44, onPressed: () => setState(() {
              _codeStep = false;
              _code.clear();
              _err = null;
            })),
      ],
    ]);
  }
}

/// The three bins illustration on the welcome screen.
class _HeroBins extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 250);
    final p = Paint();
    canvas.drawOval(Rect.fromCenter(center: const Offset(180, 262), width: 480, height: 112), p..color = C.forest3);
    canvas.drawOval(Rect.fromCenter(center: const Offset(180, 236), width: 300, height: 20), p..color = const Color(0x800F2E20));

    void bin(double x, double top, double w, Color c, String tag, void Function(Canvas) mark) {
      canvas.drawPath(
          Path()
            ..moveTo(x, top + 14)
            ..lineTo(x + w, top + 14)
            ..lineTo(x + w - 6, 236)
            ..lineTo(x + 6, 236)
            ..close(),
          p..color = c);
      canvas.drawRRect(RRect.fromLTRBR(x - 4, top, x + w + 4, top + 20, const Radius.circular(6)), p..color = c);
      mark(canvas);
      // points tag
      final cx = x + w / 2, ty = top - 36;
      canvas.drawRRect(RRect.fromLTRBR(cx - 34, ty - 15, cx + 34, ty + 15, const Radius.circular(15)), p..color = C.sun);
      final tp = TextPainter(
        text: TextSpan(text: tag, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w800, color: C.forest)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, ty - tp.height / 2));
    }

    bin(38, 104, 80, C.plastic, '+5 pts', (c) {
      c.drawRRect(RRect.fromLTRBR(52, 110, 104, 118, const Radius.circular(4)), p..color = C.forest);
      c.drawCircle(const Offset(78, 170), 14, p..color = Colors.white);
    });
    bin(132, 74, 100, C.paper, '+4 pts', (c) {
      c.drawOval(Rect.fromCenter(center: const Offset(182, 74), width: 44, height: 26), p..color = C.sun);
      c.drawRRect(RRect.fromLTRBR(168, 140, 196, 168, const Radius.circular(6)), p..color = Colors.white);
    });
    bin(246, 110, 76, C.glass, '+6 pts', (c) {
      c.drawRRect(RRect.fromLTRBR(260, 116, 308, 124, const Radius.circular(4)), p..color = C.forest);
      c.drawPath(Path()..moveTo(284, 158)..lineTo(300, 186)..lineTo(268, 186)..close(), p..color = Colors.white);
    });
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
