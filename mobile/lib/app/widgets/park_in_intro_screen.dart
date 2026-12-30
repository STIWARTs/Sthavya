import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Fullscreen intro video screen for Sthavya.
///
/// Plays [videoAsset] (`assets/intro/sthavya_intro.mp4`, 1080×2400, ~4.0s)
/// on a pure white background, then notifies [onComplete] so the host
/// cross-fades cleanly to the home/auth screen.
///
/// Respects the OS "remove animations" accessibility setting and degrades
/// gracefully if video playback cannot initialize.
class ParkInIntroScreen extends StatefulWidget {
  const ParkInIntroScreen({
    required this.onComplete,
    this.isDataReady = true,
    super.key,
  });

  /// Called once the intro video finishes (or immediately when reduced motion
  /// is enabled or playback fails) and [isDataReady] is true.
  final VoidCallback onComplete;

  /// Whether startup data (auth session, etc.) has finished loading.
  final bool isDataReady;

  static const String videoAsset = 'assets/intro/sthavya_intro.mp4';

  @override
  State<ParkInIntroScreen> createState() => _ParkInIntroScreenState();
}

class _ParkInIntroScreenState extends State<ParkInIntroScreen> {
  VideoPlayerController? _controller;
  bool _started = false;
  bool _videoFinished = false;
  bool _didComplete = false;
  bool _hasPlaybackStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _videoFinished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryComplete());
      return;
    }

    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    final controller = VideoPlayerController.asset(
      ParkInIntroScreen.videoAsset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    controller.addListener(_onVideoTick);

    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.setVolume(0);
      await controller.setLooping(false);
      await controller.play();
      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Fail open so the app never hangs on the intro screen.
      _videoFinished = true;
      _tryComplete();
    }
  }

  void _onVideoTick() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final value = controller.value;
    if (value.isPlaying) {
      _hasPlaybackStarted = true;
    }

    final duration = value.duration;
    final position = value.position;
    final reachedEnd =
        duration > Duration.zero && position >= duration - const Duration(milliseconds: 80);
    final stoppedAfterStart = _hasPlaybackStarted && !value.isPlaying && position > Duration.zero;

    if ((value.isCompleted || reachedEnd || stoppedAfterStart) && !_videoFinished) {
      _videoFinished = true;
      _tryComplete();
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
    if (_didComplete || !_videoFinished || !widget.isDataReady || !mounted) {
      return;
    }
    _didComplete = true;
    widget.onComplete();
  }

  @override
  void dispose() {
    final controller = _controller;
    controller?.removeListener(_onVideoTick);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initialized = controller != null && controller.value.isInitialized;

    return ColoredBox(
      color: Colors.white,
      child: initialized
          ? SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            )
          : const SizedBox.expand(),
    );
  }
}
