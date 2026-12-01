# Implicit, Explicit, Staggered and Physics Animations

## Contents
1. Implicit widgets cheat sheet
2. TweenAnimationBuilder
3. AnimatedSwitcher
4. Explicit animations (controller + Transition widgets)
5. Staggered animations with Interval
6. Physics (spring / fling)
7. Hero and route transitions (built-in)

---

## 1. Implicit widgets cheat sheet

Change a value → the widget animates to it. No controller, nothing to dispose.

| Want to animate | Widget |
|---|---|
| Opacity | `AnimatedOpacity` |
| Scale | `AnimatedScale` |
| Rotation (turns) | `AnimatedRotation` |
| Offset (fraction of own size) | `AnimatedSlide` |
| Size of child change | `AnimatedSize` |
| Color, radius, padding, size, decoration | `AnimatedContainer` |
| Alignment | `AnimatedAlign` |
| Position inside Stack | `AnimatedPositioned` / `AnimatedPositionedDirectional` |
| Text style | `AnimatedDefaultTextStyle` |
| Swap one child for another | `AnimatedSwitcher` / `AnimatedCrossFade` |
| Physical shape / elevation | `AnimatedPhysicalModel` |
| Theme | `AnimatedTheme` |

Prefer `AnimatedScale`/`AnimatedSlide`/`AnimatedOpacity` (paint-only) over `AnimatedContainer` size/padding changes (layout every frame).

## 2. TweenAnimationBuilder

For a custom value with no dedicated widget. Animates from the current value to the new `end` whenever `end` changes.

```dart
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.progress});
  final double progress; // 0..1

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: progress),
      duration: AppMotion.long,
      curve: AppMotion.move,
      builder: (context, value, child) =>
          CircularProgressIndicator(value: value, strokeWidth: 6),
    );
  }
}
```

Only `end` is needed; Flutter starts from the last value. Give a `begin` only for the very first run.

## 3. AnimatedSwitcher

```dart
AnimatedSwitcher(
  duration: AppMotion.short,
  switchInCurve: AppMotion.enter,
  switchOutCurve: AppMotion.exit,
  transitionBuilder: (child, animation) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animation), child: child),
  ),
  child: Text('$count', key: ValueKey(count)), // KEY IS REQUIRED when type stays the same
)
```

The `key` tells the switcher the child changed. Without it nothing animates.

## 4. Explicit animations

Use when you need play/reverse/repeat/stop, gesture control, or many synced values.

```dart
class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  late final Animation<Offset> _offset = TweenSequence<Offset>([
    TweenSequenceItem(tween: Tween(begin: Offset.zero, end: const Offset(0.04, 0)), weight: 1),
    TweenSequenceItem(tween: Tween(begin: const Offset(0.04, 0), end: const Offset(-0.04, 0)), weight: 2),
    TweenSequenceItem(tween: Tween(begin: const Offset(-0.04, 0), end: Offset.zero), weight: 1),
  ]).animate(_c);

  void shake() => _c.forward(from: 0);

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) =>
      SlideTransition(position: _offset, child: widget.child);
}
```

To trigger from a parent, expose a method via `GlobalKey<_ShakeState>` sparingly, or better: pass a `ValueListenable<int>` "trigger" counter and call `shake()` in a listener.

Transition widgets (use these before `AnimatedBuilder`): `FadeTransition`, `ScaleTransition`, `SlideTransition`, `RotationTransition`, `SizeTransition`, `AlignTransition`, `PositionedTransition`, `DecoratedBoxTransition`, `DefaultTextStyleTransition`.

`AnimatedBuilder` for anything else — always pass `child`:

```dart
AnimatedBuilder(
  animation: _c,
  child: const _HeavyCard(), // built once
  builder: (context, child) => Transform(
    alignment: Alignment.center,
    transform: Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateY(_c.value * math.pi),
    child: child,
  ),
)
```

## 5. Staggered animations with Interval

One controller, many animations, each in a time window.

```dart
late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

Animation<double> _window(double start, double end) =>
    CurvedAnimation(parent: _c, curve: Interval(start, end, curve: AppMotion.enter));

late final _titleFade = _window(0.0, 0.4);
late final _subtitleFade = _window(0.2, 0.6);
late final _buttonScale = Tween(begin: 0.8, end: 1.0).animate(_window(0.5, 1.0));
```

Each animated element is still its own widget that receives its `Animation<double>`:

```dart
class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(animation),
          child: child,
        ),
      );
}
```

For simple list stagger prefer `flutter_animate` (`references/packages.md`).

## 6. Physics

```dart
import 'package:flutter/physics.dart';

void _springBack(Offset from, Velocity velocity, Size size) {
  _alignAnim = _c.drive(AlignmentTween(begin: _dragAlignment, end: Alignment.center));
  final unitVelocity = Offset(
    velocity.pixelsPerSecond.dx / size.width,
    velocity.pixelsPerSecond.dy / size.height,
  ).distance;
  const spring = SpringDescription(mass: 1, stiffness: 300, damping: 20);
  _c.animateWith(SpringSimulation(spring, 0, 1, -unitVelocity));
}
```

Full drag example: `references/templates.md` → Spring drag. Tune: higher `stiffness` = faster, lower `damping` = more bounce.

## 7. Hero and route transitions (built-in)

- `Hero(tag: 'avatar-$id', child: ...)` on both screens with the same unique tag. Keep the child visually similar; wrap text in `Material(type: MaterialType.transparency)` to avoid yellow underline flashes.
- Custom route: `PageRouteBuilder(transitionDuration: AppMotion.medium, pageBuilder: (_, __, ___) => const DetailPage(), transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child))`.
- App-wide: set `pageTransitionsTheme` in `ThemeData` (Material motion builders in `references/packages.md`).
