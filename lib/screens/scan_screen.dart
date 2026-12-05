import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/game.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'success_screen.dart';

enum _Loc { checking, ok, far, error }

/// Scan a bin's QR code (or type its number), then log what you dropped.
class ScanScreen extends StatefulWidget {
  final Bin? bin;
  const ScanScreen({super.key, this.bin});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late final _api = context.read<AppState>().api;
  final _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode], detectionSpeed: DetectionSpeed.noDuplicates);
  Bin? _bin;
  bool _looking = false;
  String? _msg;

  _Loc _loc = _Loc.checking;
  double? _distance;
  String? _locMsg;

  int _items = 1;
  Uint8List? _photo;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    if (widget.bin != null) _found(widget.bin!);
  }

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _lookup(String? raw) async {
    if (_looking || _bin != null) return;
    final id = parseBinCode(raw);
    if (id == null) {
      setState(() => _msg = "That code isn't a BinGo bin. Try again or type the bin number.");
      return;
    }
    setState(() {
      _looking = true;
      _msg = null;
    });
    try {
      final b = await _api.bin(id);
      if (!mounted) return;
      if (b == null) {
        setState(() => _msg = "We couldn't find bin ${id.replaceFirst('BIN', '')}.");
      } else {
        HapticFeedback.mediumImpact();
        _found(b);
      }
    } catch (e) {
      if (mounted) setState(() => _msg = '$e');
    }
    if (mounted) setState(() => _looking = false);
  }

  void _found(Bin b) {
    if (_scanner.value.isRunning) _scanner.stop();
    setState(() {
      _bin = b;
      _items = 1;
      _photo = null;
      _err = null;
    });
    _checkLocation();
  }

  Future<void> _checkLocation() async {
    final b = _bin!;
    if (_api.isDemo) {
      setState(() => _loc = _Loc.ok);
      return;
    }
    setState(() => _loc = _Loc.checking);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'Turn on location (GPS) to log a drop.';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw 'BinGo needs your location to check you are at the bin. Allow it in Settings.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      final d = distanceM(pos.latitude, pos.longitude, b.lat, b.lng);
      final slack = pos.accuracy.clamp(0, 60).toDouble();
      if (!mounted) return;
      setState(() {
        _distance = d;
        _loc = d <= maxBinDistanceM + slack ? _Loc.ok : _Loc.far;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loc = _Loc.error;
        _locMsg = e is String ? e : 'Could not find your location. Step outside or try again.';
      });
    }
  }

  Future<void> _snap() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1024, imageQuality: 60);
      if (x != null) {
        final bytes = await x.readAsBytes();
        if (mounted) setState(() => _photo = bytes);
      }
    } catch (_) {
      if (mounted) toast(context, 'Could not open the camera.');
    }
  }

  Future<void> _log() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final r = await _api.logDrop(bin: _bin!, items: _items, photo: _photo);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SuccessScreen(result: r, bin: _bin!)));
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _manual() async {
    final code = await sheet<String>(context, const _ManualSheet());
    if (code == null || code.isEmpty) return;
    setState(() => _bin = null);
    _lookup(code);
  }

  ({DropResult? r, String? error}) get _preview {
    final p = context.read<AppState>().profile;
    if (_bin == null || p == null) return (r: null, error: null);
    try {
      return (r: scoreDrop(p, _bin!, items: _items, photo: _photo != null), error: null);
    } catch (e) {
      return (r: null, error: '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>(); // rebuild preview when the profile changes
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: C.forest,
        body: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18, top + 12, 18, 12),
            child: Row(children: [
              _darkRound(Icons.close_rounded, 'Close', () => Navigator.pop(context)),
              const Expanded(child: Center(child: Text('Scan a bin', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)))),
              _darkRound(Icons.tag_rounded, 'Type bin number', _manual),
            ]),
          ),
          Expanded(child: _bin == null ? _cameraView() : _binStage(_bin!)),
          if (_bin != null) _dropPanel(_bin!),
        ]),
      ),
    );
  }

  Widget _darkRound(IconData icon, String tip, VoidCallback onTap) => Tooltip(
        message: tip,
        child: Material(
          color: C.forest2,
          shape: const CircleBorder(),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 22))),
        ),
      );

  Widget _cameraView() {
    return Stack(fit: StackFit.expand, children: [
      ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: MobileScanner(
          controller: _scanner,
          onDetect: (capture) {
            for (final b in capture.barcodes) {
              if (b.rawValue != null) {
                _lookup(b.rawValue);
                break;
              }
            }
          },
          errorBuilder: (context, error) => Container(
            color: C.forest,
            padding: const EdgeInsets.all(28),
            alignment: Alignment.center,
            child: Text(
              error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? 'BinGo needs the camera to scan bins. Allow it in Settings, or tap # to type the bin number.'
                  : 'The camera is not available. Tap # to type the bin number.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ),
      ),
      const Center(child: _Frame(size: 230)),
      Positioned(
        left: 24,
        right: 24,
        bottom: 36,
        child: Column(children: [
          if (_looking) const Spinner(color: C.sun),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
            child: Text(_msg ?? 'Point your camera at the code on the bin.',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ]),
      ),
    ]);
  }

  Widget _binStage(Bin b) {
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth * 0.62).clamp(160.0, 260.0).toDouble();
      return Stack(alignment: Alignment.bottomCenter, children: [
        Positioned.fill(child: CustomPaint(painter: _Stripes())),
        Container(
          width: w,
          height: c.maxHeight - 40,
          margin: const EdgeInsets.only(top: 40),
          decoration: BoxDecoration(color: materialColor(b.material), borderRadius: const BorderRadius.vertical(top: Radius.circular(18))),
          child: Column(children: [
            const SizedBox(height: 14),
            Container(width: w * 0.55, height: 12, decoration: BoxDecoration(color: C.forest, borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 22),
            _Frame(
              size: 130,
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.qr_code_2_rounded, size: 52, color: C.ink),
                  Text('BIN ${b.number}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ]),
        ),
        Positioned(
          top: 4,
          child: Pill(const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle_outline), SizedBox(width: 6), Text('Bin found')])),
        ),
      ]);
    });
  }

  Widget _dropPanel(Bin b) {
    final prev = _preview;
    final mat = materials[b.material];
    final bottom = MediaQuery.of(context).padding.bottom;
    Widget box(Widget child) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(border: Border.all(color: C.line, width: 1.5), borderRadius: BorderRadius.circular(16)),
          child: child,
        );
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      padding: EdgeInsets.fromLTRB(18, 10, 18, 14 + bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(5)))),
        const SizedBox(height: 12),
        Row(children: [
          BinIcon(b.material),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              Text('Bin ${b.number}, takes ${mat?.label.toLowerCase()} only', style: small),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        _locationPill(),
        const SizedBox(height: 12),
        box(Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Items', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text('Up to $maxItems per drop', style: small),
            ]),
          ),
          _StepBtn(Icons.remove, false, () => setState(() => _items = _items > 1 ? _items - 1 : 1)),
          SizedBox(width: 40, child: Text('$_items', textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800))),
          _StepBtn(Icons.add, true, () => setState(() => _items = _items < maxItems ? _items + 1 : maxItems)),
        ])),
        const SizedBox(height: 10),
        box(Row(children: [
          if (_photo != null)
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(_photo!, width: 40, height: 40, fit: BoxFit.cover))
          else
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xFFF1F0EA), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.photo_camera_outlined, size: 21),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_photo != null ? 'Photo added' : 'Add a photo', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const Text('Optional, +$photoBonus pts', style: small),
            ]),
          ),
          OutlinedButton(
            onPressed: _snap,
            style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: C.line, width: 1.5), foregroundColor: C.ink),
            child: Text(_photo != null ? 'Retake' : 'Snap', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ])),
        if (prev.r != null) ...[
          const SizedBox(height: 12),
          const Divider(height: 1, color: C.line),
          const SizedBox(height: 8),
          for (final l in prev.r!.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [Expanded(child: Text(l.label, style: muted)), Text('+${l.pts}', style: bold)]),
            ),
        ],
        if ((prev.error ?? _err) != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text((prev.error ?? _err)!, style: const TextStyle(color: Color(0xFFB3261E)))),
        const SizedBox(height: 12),
        Btn(
          'Log drop',
          busy: _busy,
          onPressed: _loc == _Loc.ok && prev.r != null ? _log : null,
          trailing: Pill(Text('+${prev.r?.points ?? 0} pts', style: const TextStyle(fontSize: 15))),
        ),
      ]),
    );
  }

  Widget _locationPill() {
    switch (_loc) {
      case _Loc.ok:
        return const Pill(Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle_outline), SizedBox(width: 6), Text("You're at this bin")]),
            bg: C.greenSoft, fg: C.green);
      case _Loc.checking:
        return const Pill(
            Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 8),
              Text("Checking you're at the bin…"),
            ]),
            bg: Color(0xFFEEEEEE),
            fg: C.ink);
      case _Loc.far:
      case _Loc.error:
        return GestureDetector(
          onTap: _checkLocation,
          child: Pill(
            Text(_loc == _Loc.far
                ? "You're ${_distance!.round()} m away. Get closer, then tap to retry."
                : '${_locMsg ?? ''} Tap to retry.'),
            bg: const Color(0xFFFDE4DC),
            fg: const Color(0xFFA33A1A),
          ),
        );
    }
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _StepBtn(this.icon, this.filled, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? C.forest : Colors.white,
            border: Border.all(color: filled ? C.forest : C.ink, width: 2),
          ),
          child: Icon(icon, size: 19, color: filled ? Colors.white : C.ink),
        ),
      );
}

/// Yellow corner brackets around the QR code.
class _Frame extends StatelessWidget {
  final double size;
  final Widget? child;
  const _Frame({required this.size, this.child});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(foregroundPainter: _FramePainter(), child: child));
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = C.sun
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    const l = 30.0;
    for (final (x, y, dx, dy) in [(0.0, 0.0, 1, 1), (s.width, 0.0, -1, 1), (0.0, s.height, 1, -1), (s.width, s.height, -1, -1)]) {
      canvas.drawPath(Path()..moveTo(x + dx * l, y)..lineTo(x, y)..lineTo(x, y + dy * l), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF1A4632);
    for (double y = 16; y < size.height; y += 17) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ManualSheet extends StatefulWidget {
  const _ManualSheet();
  @override
  State<_ManualSheet> createState() => _ManualSheetState();
}

class _ManualSheetState extends State<_ManualSheet> {
  final _c = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final demo = context.read<AppState>().api.isDemo;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Type the bin number', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('It\'s printed under the code, e.g. "BIN 42".', style: small),
      const SizedBox(height: 16),
      TextField(
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(
          prefixText: 'BIN  ',
          hintText: '42',
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line, width: 1.5)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.forest, width: 1.5)),
        ),
      ),
      const SizedBox(height: 16),
      Btn('Find bin', onPressed: _c.text.isEmpty ? null : () => Navigator.pop(context, _c.text)),
      if (demo) const Padding(padding: EdgeInsets.only(top: 10), child: Center(child: Text('Demo bins: 42, 7, 12, 15, 21, 23, 30', style: small))),
    ]);
  }
}
