import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  /// Screen to open when the animation is finished.
  final Widget next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF0C1421);
  static const _gold = Color(0xFFC5A059);
  static const _layers = ['star', 'arabic', 'name', 'subtitle'];

  // Centre of the star inside the square artwork.
  static const _starCentre = Alignment(-0.004, -0.473);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  Future<void> _start() async {
    // Load the images first so nothing pops in half way.
    await Future.wait([
      for (final n in _layers)
        precacheImage(AssetImage('assets/splash/$n.png'), context),
    ]);
    if (!mounted) return;
    await _c.forward().orCancel.catchError((_) {});
    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => widget.next,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Progress (0..1) of one step between [begin] and [end] of the timeline.
  double _step(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      Interval(begin, end, curve: curve).transform(_c.value);

  Widget _image(String name) =>
      Image.asset('assets/splash/$name.png', fit: BoxFit.contain);

  Widget _fadeUp(String name, double t) => Opacity(
    opacity: t,
    child: FractionalTranslation(
      translation: Offset(0, 0.03 * (1 - t)),
      child: _image(name),
    ),
  );

  /// Reveals the Arabic name from right to left, the way it is written.
  Widget _writeOn(String name, double t) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) {
      // The word spans x = 0.29 .. 0.71 of the artwork.
      final edge = 0.72 - t * 0.50;
      return LinearGradient(
        colors: const [Colors.transparent, Colors.white],
        stops: [edge, edge + 0.06],
      ).createShader(rect);
    },
    child: _image(name),
  );

  @override
  Widget build(BuildContext context) {
    final side = math.min(MediaQuery.sizeOf(context).shortestSide, 520.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: SizedBox.square(
            dimension: side,
            // The artwork sits a little high, so nudge it to the middle.
            child: FractionalTranslation(
              translation: const Offset(0, 0.08),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final star = _step(0.0, 0.36, Curves.easeOutBack);
                  final spin = _step(0.0, 0.40);
                  final glow = math.sin(math.pi * _step(0.22, 0.70, Curves.linear));

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Soft flash of light behind the star.
                      Align(
                        // Placed so that the glow is centred on the star.
                        alignment: const Alignment(-0.007, -0.86),
                        child: FractionallySizedBox(
                          widthFactor: 0.45,
                          heightFactor: 0.45,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [
                                _gold.withAlpha((90 * glow).round()),
                                _gold.withAlpha(0),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: _step(0.0, 0.18),
                        child: Transform.scale(
                          scale: star,
                          alignment: _starCentre,
                          child: Transform.rotate(
                            angle: -math.pi * (1 - spin),
                            alignment: _starCentre,
                            child: _image('star'),
                          ),
                        ),
                      ),
                      _writeOn('arabic', _step(0.26, 0.64, Curves.easeInOut)),
                      _fadeUp('name', _step(0.56, 0.80)),
                      _fadeUp('subtitle', _step(0.70, 0.94)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
