import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tabib_app/core/extension/app_extension.dart';

/// Caller avatar with a soft ring that pulses outward while the call rings.
///
/// Explicit repeating controller (the pulse loops until the screen closes),
/// drawn with Scale/FadeTransition so no frame calls setState. Respects
/// reduced motion by showing a static avatar.
class PulsingCallerAvatar extends StatefulWidget {
  const PulsingCallerAvatar({
    super.key,
    required this.name,
    required this.avatarUrl,
  });

  final String name;
  final String avatarUrl;

  @override
  State<PulsingCallerAvatar> createState() => _PulsingCallerAvatarState();
}

class _PulsingCallerAvatarState extends State<PulsingCallerAvatar>
    with SingleTickerProviderStateMixin {
  static const double _radius = 64;
  static const Duration _period = Duration(milliseconds: 1600);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1,
    end: 1.45,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  late final Animation<double> _fade = Tween<double>(
    begin: 0.45,
    end: 0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    const size = _radius * 2;

    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size * 1.5,
        child: Stack(
          alignment: Alignment.center,
          children: [
            FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.whiteColor,
                  ),
                ),
              ),
            ),
            _Avatar(name: widget.name, url: widget.avatarUrl, radius: _radius),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.url, required this.radius});

  final String name;
  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final trimmed = name.trim();
    final initial = Text(
      trimmed.isNotEmpty ? trimmed.characters.first.toUpperCase() : '?',
      style: theme.bold24.copyWith(color: theme.whiteColor),
    );

    if (url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: theme.primaryColor300,
        child: initial,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: theme.primaryColor300,
      foregroundImage: CachedNetworkImageProvider(url),
      onForegroundImageError: (_, _) {},
      child: initial,
    );
  }
}
