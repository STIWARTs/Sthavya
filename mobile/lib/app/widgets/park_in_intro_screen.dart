import 'package:material_ui/material_ui.dart';

/// Animated "Park In" intro screen for Sthavya (~2.5 s, pure white canvas).
///
/// Timeline (total 2500 ms):
/// - 0.0–0.8s: blue upper half glides in from the right and black lower half
///   from the left, with ease-out and a very slight settle.
/// - 0.8–1.2s: locked S performs one subtle scale pulse (1.0 -> 1.04 -> 1.0).
/// - 1.2–1.8s: "Sthavya" fades in and slides up below the logo.
/// - 1.6–2.1s: tagline "Find. Book. Park." fades in, small and grey.
/// - 2.1–2.5s: hold, then notify [onComplete] so the host cross-fades out.
class ParkInIntroScreen extends StatefulWidget {
  const ParkInIntroScreen({
    required this.onComplete,
    this.isDataReady = true,
    super.key,
  });

  /// Called once the animation has finished (or immediately when reduced
  /// motion is enabled) and [isDataReady] is true.
  final VoidCallback onComplete;

  /// Whether startup data (auth session, etc.) has finished loading.
  final bool isDataReady;

  static const String blueLayerAsset = 'assets/images/sthavya_logo_blue.png';
  static const String blackLayerAsset = 'assets/images/sthavya_logo_black.png';
  static const Color accentBlue = Color(0xFF2433C6);
  static const Duration totalDuration = Duration(milliseconds: 2500);

  @override
  State<ParkInIntroScreen> createState() => _ParkInIntroScreenState();
}

class _ParkInIntroScreenState extends State<ParkInIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _blueSlide;
  late final Animation<double> _blackSlide;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _pulseScale;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _titleOffset;
  late final Animation<double> _taglineOpacity;

  bool _didComplete = false;
  bool _animationFinished = false;
  bool _started = false;
  bool _reducedMotion = false;

  // Gentle ease-out with a very slight settle (no bounce).
  static const Curve _parkCurve = Cubic(0.18, 0.96, 0.28, 1.03);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ParkInIntroScreen.totalDuration,
    );

    // 0.0 - 0.8s (0.00 - 0.32)
    final glideCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.00, 0.32, curve: _parkCurve),
    );
    _blueSlide = Tween<double>(begin: 1.0, end: 0.0).animate(glideCurve);
    _blackSlide = Tween<double>(begin: -1.0, end: 0.0).animate(glideCurve);

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.00, 0.08, curve: Curves.easeOut),
    );

    // 0.8 - 1.2s (0.32 - 0.48): subtle 1.0 -> 1.04 -> 1.0 pulse
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 50,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.48),
      ),
    );

    // 1.2 - 1.8s (0.48 - 0.72): "Sthavya" fades and slides up
    final titleCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.72, curve: Curves.easeOutCubic),
    );
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(titleCurve);
    _titleOffset = Tween<double>(begin: 16.0, end: 0.0).animate(titleCurve);

    // 1.6 - 2.1s (0.64 - 0.84): tagline fades in
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.64, 0.84, curve: Curves.easeOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationFinished = true;
        _tryComplete();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(ParkInIntroScreen.blueLayerAsset), context);
    precacheImage(const AssetImage(ParkInIntroScreen.blackLayerAsset), context);

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _reducedMotion = disableAnimations;

    if (!_started) {
      _started = true;
      if (_reducedMotion) {
        _controller.value = 1.0;
        _animationFinished = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryComplete());
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant ParkInIntroScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isDataReady && !oldWidget.isDataReady) {
      _tryComplete();
    }
  }

  void _tryComplete() {
    if (_didComplete || !_animationFinished || !widget.isDataReady || !mounted) {
      return;
    }
    _didComplete = true;
    widget.onComplete();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final logoSize = (screenWidth * 0.34).clamp(112.0, 148.0);
    // Start each half cleanly off to the side of its final resting position.
    final travelDistance = screenWidth * 0.62;

    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final blueDx = _blueSlide.value * travelDistance;
            final blackDx = _blackSlide.value * travelDistance;
            final scale = _pulseScale.value;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RepaintBoundary(
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: _logoOpacity.value,
                      child: SizedBox(
                        width: logoSize,
                        height: logoSize,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Transform.translate(
                              offset: Offset(blueDx, 0),
                              child: Image.asset(
                                ParkInIntroScreen.blueLayerAsset,
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(blackDx, 0),
                              child: Image.asset(
                                ParkInIntroScreen.blackLayerAsset,
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Opacity(
                  opacity: _titleOpacity.value,
                  child: Transform.translate(
                    offset: Offset(0, _titleOffset.value),
                    child: Text(
                      'Sthavya',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: const Color(0xFF0D1321),
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        height: 1.05,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Opacity(
                  opacity: _taglineOpacity.value,
                  child: Text(
                    'Find. Book. Park.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF6B7280),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                      height: 1.2,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
