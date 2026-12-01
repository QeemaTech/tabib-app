# Widget Architecture for Animated UI

## Contents
1. Folder structure
2. Why classes, not helper methods
3. Splitting files with `part` (250-line rule)
4. Choosing Stateless / Stateful / ValueNotifier / ChangeNotifier
5. Controller lifecycle
6. The `AppMotion` constants class

---

## 1. Folder structure

```
lib/
├── core/
│   └── motion/
│       └── app_motion.dart          # durations, curves, reduced-motion helper
├── shared/
│   └── widgets/
│       └── animated/                # reusable animated widgets (one public widget per file)
│           ├── press_scale.dart
│           ├── fade_slide_in.dart
│           └── pulse.dart
└── features/
    └── profile/
        └── widgets/
            ├── profile_header.dart          # public widget + `part` directives
            ├── profile_header_avatar.dart   # part of profile_header.dart
            └── profile_header_stats.dart    # part of profile_header.dart
```

Rules: one **public** widget per file; its private helpers live in the same file or its `part` files; reusable animations go in `shared/widgets/animated/`.

## 2. Why classes, not helper methods

```dart
// BAD — rebuilds with the parent, can't be const, no own element.
Widget _buildBadge() => AnimatedScale(scale: _hot ? 1.2 : 1, ...);

// GOOD — separate element, rebuilds only when `hot` changes, can be const.
class _Badge extends StatelessWidget {
  const _Badge({required this.hot});
  final bool hot;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: hot ? 1.2 : 1,
      duration: AppMotion.short,
      curve: AppMotion.enter,
      child: const _BadgeDot(),
    );
  }
}
```

## 3. Splitting files with `part` (250-line rule)

When a file goes over 250 lines, move private widgets into part files. Private names (`_Foo`) stay accessible because parts share one library.

`profile_header.dart`:
```dart
import 'package:flutter/material.dart';
import '../../../core/motion/app_motion.dart';

part 'profile_header_avatar.dart';
part 'profile_header_stats.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(children: [const _Avatar(), _Stats(name: name)]);
  }
}
```

`profile_header_avatar.dart`:
```dart
part of 'profile_header.dart';

class _Avatar extends StatelessWidget {
  const _Avatar();
  @override
  Widget build(BuildContext context) => const CircleAvatar(radius: 32);
}
```

Notes: part files cannot have their own `import`s — all imports go in the main file. Split by meaning (avatar, stats), not by line count alone. If a private widget becomes useful elsewhere, promote it to a public widget in `shared/`.

## 4. Choosing the state tool

| Situation | Use |
|---|---|
| Animates purely from constructor inputs (implicit widgets) | `StatelessWidget` |
| Owns an `AnimationController`, `ScrollController`, `FocusNode` | `StatefulWidget` + ticker mixin |
| One local value toggles/changes (pressed, expanded, selected index) | `ValueNotifier<T>` + `ValueListenableBuilder` |
| Several related local values that change together | small `ChangeNotifier` + `ListenableBuilder` |
| Combine several listenables | `Listenable.merge([a, b])` + `ListenableBuilder` |

ValueNotifier pattern — only the builder rebuilds, never the whole widget:

```dart
class ExpandableTile extends StatefulWidget {
  const ExpandableTile({super.key, required this.title, required this.body});
  final Widget title;
  final Widget body;

  @override
  State<ExpandableTile> createState() => _ExpandableTileState();
}

class _ExpandableTileState extends State<ExpandableTile> {
  final _expanded = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => _expanded.value = !_expanded.value,
          child: widget.title,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _expanded,
          child: widget.body, // built once
          builder: (context, open, child) => AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: open ? child : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }
}
```

The notifier can also be passed into a child widget (`_Chevron(expanded: _expanded)`) so each part listens on its own.

## 5. Controller lifecycle

```dart
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, this.duration = const Duration(milliseconds: 1200)});
  final Widget child;
  final Duration duration;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);
  late final Animation<double> _scale = Tween(begin: 1.0, end: 1.08)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didUpdateWidget(covariant Pulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller
        ..duration = widget.duration
        ..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
```

Checklist: create in `initState` or `late final`; never create in `build`; check `mounted` after any `await` before touching the controller; dispose before `super.dispose()`.

## 6. `AppMotion` constants

```dart
import 'package:flutter/material.dart';

abstract final class AppMotion {
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 450);
  static const Duration stagger = Duration(milliseconds: 50);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve move = Curves.easeInOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// Returns Duration.zero when the user asked the OS to reduce motion.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}
```

Usage: `duration: AppMotion.of(context, AppMotion.medium)`.
