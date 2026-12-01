# Animation Templates

Copy, rename, adapt. All assume `AppMotion` from `widget-architecture.md`. Each public widget goes in its own file under `shared/widgets/animated/` (or the feature's `widgets/`).

## Contents
1. PressScale — tap feedback (ValueNotifier + implicit)
2. FadeSlideIn — one-shot entrance (explicit, reusable)
3. Staggered list (flutter_animate)
4. ExpandCard — expand/collapse with rotating chevron
5. Shimmer skeleton (flutter_animate)
6. AnimatedCounter (TweenAnimationBuilder)
7. Pulse / looping attention (see widget-architecture.md §5)
8. Hero avatar
9. Container transform card (see packages.md §5)
10. Bottom-nav fade through (see packages.md §6)
11. SpringDrag — drag and spring back (physics)
12. Animated toggle button with icon swap

---

## 1. PressScale

```dart
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.onTap, this.scale = 0.96});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  final _pressed = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressed.value = true,
      onTapUp: (_) => _pressed.value = false,
      onTapCancel: () => _pressed.value = false,
      onTap: widget.onTap,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed,
        child: widget.child,
        builder: (context, pressed, child) => AnimatedScale(
          scale: pressed ? widget.scale : 1,
          duration: AppMotion.micro,
          curve: AppMotion.enter,
          child: child,
        ),
      ),
    );
  }
}
```

## 2. FadeSlideIn

```dart
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 0.1),
  });
  final Widget child;
  final Duration delay;
  final Offset offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AppMotion.medium);
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: AppMotion.enter);
  late final Animation<Offset> _slide =
      Tween(begin: widget.offset, end: Offset.zero).animate(_curve);

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (widget.delay > Duration.zero) await Future<void>.delayed(widget.delay);
    if (mounted) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
```

## 3. Staggered list (flutter_animate)

```dart
class OrdersList extends StatelessWidget {
  const OrdersList({super.key, required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: orders.length,
      itemBuilder: (context, i) => _OrderTile(order: orders[i])
          .animate(key: ValueKey(orders[i].id))
          .fadeIn(delay: (i.clamp(0, 8) * 50).ms, duration: AppMotion.medium)
          .slideY(begin: 0.1, end: 0, curve: AppMotion.enter),
    );
  }
}
```

## 4. ExpandCard

```dart
class ExpandCard extends StatefulWidget {
  const ExpandCard({super.key, required this.title, required this.body});
  final String title;
  final Widget body;

  @override
  State<ExpandCard> createState() => _ExpandCardState();
}

class _ExpandCardState extends State<ExpandCard> {
  final _open = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(widget.title),
            trailing: _Chevron(open: _open),
            onTap: () => _open.value = !_open.value,
          ),
          _Body(open: _open, child: widget.body),
        ],
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron({required this.open});
  final ValueListenable<bool> open;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: open,
      builder: (context, isOpen, child) => AnimatedRotation(
        turns: isOpen ? 0.5 : 0,
        duration: AppMotion.short,
        curve: AppMotion.move,
        child: child,
      ),
      child: const Icon(Icons.expand_more),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.open, required this.child});
  final ValueListenable<bool> open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: open,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
      builder: (context, isOpen, child) => AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.move,
        alignment: Alignment.topCenter,
        child: isOpen ? child : const SizedBox(width: double.infinity),
      ),
    );
  }
}
```
(`ValueListenable` comes from `package:flutter/foundation.dart`.)

## 5. Shimmer skeleton

```dart
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return RepaintBoundary(
      child: Row(
        children: [
          _Box(size: const Size(48, 48), color: base),
          const SizedBox(width: 12),
          Expanded(child: _Box(size: const Size(double.infinity, 14), color: base)),
        ],
      )
          .animate(onPlay: (c) => c.repeat())
          .shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.3)),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.size, required this.color});
  final Size size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      );
}
```
(On Flutter < 3.27 use `withOpacity(0.3)` and `surfaceVariant`.)

## 6. AnimatedCounter

```dart
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({super.key, required this.value, this.style});
  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(end: value),
      duration: AppMotion.long,
      curve: AppMotion.move,
      builder: (context, v, _) => Text(
        '$v',
        style: (style ?? const TextStyle())
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}
```
Tabular figures stop the text width from jumping. Import `dart:ui` for `FontFeature` if needed.

## 8. Hero avatar

```dart
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.userId, required this.url, this.radius = 24});
  final String userId;
  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'avatar-$userId',
        child: CircleAvatar(radius: radius, backgroundImage: NetworkImage(url)),
      );
}
```
Use the same widget (different `radius`) on list and detail screens.

## 11. SpringDrag

```dart
import 'package:flutter/physics.dart';

class SpringDrag extends StatefulWidget {
  const SpringDrag({super.key, required this.child});
  final Widget child;

  @override
  State<SpringDrag> createState() => _SpringDragState();
}

class _SpringDragState extends State<SpringDrag> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(vsync: this)
    ..addListener(_onTick);
  final _offset = ValueNotifier<Offset>(Offset.zero);
  Offset _start = Offset.zero;

  static const _spring = SpringDescription(mass: 1, stiffness: 400, damping: 22);

  void _onTick() => _offset.value = Offset.lerp(_start, Offset.zero, _c.value)!;

  void _onEnd(DragEndDetails d) {
    _start = _offset.value;
    final distSq = _start.distanceSquared;
    final v = d.velocity.pixelsPerSecond;
    // Velocity toward the origin, in "units of the drag distance" per second.
    final speed = distSq == 0 ? 0.0 : -(v.dx * _start.dx + v.dy * _start.dy) / distSq;
    _c.animateWith(SpringSimulation(_spring, 0, 1, speed));
  }

  @override
  void dispose() {
    _c.dispose();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => _c.stop(),
      onPanUpdate: (d) => _offset.value += d.delta,
      onPanEnd: _onEnd,
      child: ValueListenableBuilder<Offset>(
        valueListenable: _offset,
        child: widget.child,
        builder: (context, o, child) => Transform.translate(offset: o, child: child),
      ),
    );
  }
}
```
The listener only updates a notifier — no `setState`; only the `Transform` rebuilds.

## 12. Animated toggle with icon swap

```dart
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.isFavorite, required this.onChanged});
  final bool isFavorite;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => onChanged(!isFavorite),
      icon: AnimatedSwitcher(
        duration: AppMotion.short,
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(isFavorite),
          color: isFavorite ? Colors.red : null,
        ),
      ),
    );
  }
}
```
