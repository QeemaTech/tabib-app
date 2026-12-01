---
name: flutter-animations
description: Rules and patterns for building smooth, high-performance Flutter UI animations with clean widget architecture. Use this skill whenever the user writes, fixes, reviews or refactors any Flutter UI that moves, transitions or reacts — animated buttons, page/route transitions, Hero, staggered lists, loaders, shimmer, expand/collapse, counters, gestures, AnimationController, Tween, AnimatedBuilder, implicit animations, flutter_animate, or the animations package — even if the user only says "make it look nicer", "add some motion", "it feels laggy/janky" or "split this widget".
---

# Flutter Animations

Build animations that are smooth (60/120 fps), easy to read, and split into small focused widgets. Use only built-in Flutter state tools (StatelessWidget, StatefulWidget, ValueNotifier, ChangeNotifier) plus two packages: `flutter_animate` and `animations`.

## Reference files — read when relevant

| File | Read when |
|---|---|
| `references/widget-architecture.md` | Splitting widgets, file size, `part` files, ValueNotifier patterns, controller lifecycle |
| `references/implicit-explicit.md` | Choosing/writing implicit, explicit, staggered or physics animations |
| `references/performance.md` | Any jank complaint, heavy lists, blur/shadow/clip, or a code review |
| `references/packages.md` | Using `flutter_animate` or `animations` (Material motion) |
| `references/templates.md` | Need a ready pattern: press button, staggered list, expand card, shimmer, counter, pulse, hero, container transform, tab switch, spring drag |

## 1. Pick the simplest tool that works (decision ladder)

Go down the ladder and stop at the first step that fits. Simpler tools have less code, fewer bugs and nothing to dispose.

1. **Implicit widget** — a value changes and the UI should animate to it (size, color, opacity, alignment, padding, position, scale).
   `AnimatedContainer`, `AnimatedOpacity`, `AnimatedScale`, `AnimatedSlide`, `AnimatedAlign`, `AnimatedPadding`, `AnimatedSize`, `AnimatedSwitcher`, `AnimatedCrossFade`, `AnimatedDefaultTextStyle`.
2. **`TweenAnimationBuilder`** — a custom value (number, color, offset) animating to a target with no built-in widget for it.
3. **`flutter_animate`** — entrance effects, chained/sequenced effects, shimmer, simple loops, list stagger. Shortest code for "fade + slide + scale" combos.
4. **`animations` package** — screen and container transitions following Material motion: `OpenContainer`, `SharedAxisTransition`, `FadeThroughTransition`, `FadeScaleTransition`, `PageTransitionSwitcher`.
5. **Explicit `AnimationController`** — you need to play/pause/reverse/repeat on demand, drive from a gesture, sync several animations, or stagger with `Interval`. Use `*Transition` widgets (`FadeTransition`, `ScaleTransition`, `SlideTransition`, `RotationTransition`, `SizeTransition`) or `AnimatedBuilder`.
6. **Physics** — drag release, fling, spring-back: `controller.animateWith(SpringSimulation(...))` or `controller.fling()`.
7. **`CustomPainter` + controller** — only for drawing that no widget can express (waves, custom progress rings, particles).

## 2. Widget architecture rules

- **Every animated piece is its own widget class.** Never write `Widget _buildHeader()` helper methods for UI — a method rebuilds with its parent; a class rebuilds only when its own inputs change and can be `const`.
- **Private widgets are welcome.** Use `_AnimatedBadge`, `_CardFront` etc. inside the file of the public widget that uses them.
- **Max 250 lines per file.** When a file passes 250 lines, move private widgets into `part` files (`library`-private access is kept). See `references/widget-architecture.md`.
- **Smallest owner wins.** Put the `AnimationController` / `ValueNotifier` in the lowest widget that needs it, so a tick never rebuilds the whole screen.
- **StatelessWidget by default.** Use StatefulWidget only when the widget owns a controller, a notifier, a focus node or other mutable state.
- **Local reactive values → `ValueNotifier` + `ValueListenableBuilder`.** Wrap only the part that changes. Several related values → a small `ChangeNotifier` + `ListenableBuilder`.
- **Always dispose** controllers, notifiers, and anything with `dispose()`, in reverse order of creation, before `super.dispose()`.
- **Ticker mixin:** `SingleTickerProviderStateMixin` for one controller, `TickerProviderStateMixin` for several.
- **Handle input changes:** if the widget's duration/target comes from constructor params, update the controller in `didUpdateWidget`.
- **Pass data down, events up.** Animated child widgets take values + callbacks; they don't reach into parents.

## 3. Performance rules (non-negotiable)

- Use `*Transition` widgets or `AnimatedBuilder` — never call `setState` on every tick.
- In `AnimatedBuilder` / `ValueListenableBuilder` / `ListenableBuilder` pass the static subtree as `child:` so it is built once.
- Animate opacity with `FadeTransition` / `AnimatedOpacity`, never by wrapping `Opacity` inside a builder.
- Prefer transform-based motion (`ScaleTransition`, `SlideTransition`, `Transform`) over animating layout (`width`, `height`, `padding`) — layout animation re-lays out every frame.
- Wrap continuously animating areas (loaders, pulses, Lottie-like loops) in `RepaintBoundary`.
- Use `const` constructors everywhere possible.
- Avoid animating `BackdropFilter`, `ClipPath`, `ShaderMask`, big `BoxShadow` blurs — they trigger expensive `saveLayer`. If unavoidable, keep them small and isolated in a `RepaintBoundary`.
- Stop looping animations when off-screen or when the app is paused (`TickerMode`, visibility, `AppLifecycleListener`).
- Long lists: animate items with `ListView.builder` (lazy), animate only first entrance, keep per-item animation cheap.
- Verify in **profile mode** (`flutter run --profile`) with DevTools Performance view and "Highlight repaints". Never judge smoothness in debug mode.

## 4. Motion design defaults

- **Durations:** micro-interactions 100–200 ms; component changes 250–350 ms; screen transitions 300–500 ms. Nothing user-blocking over 500 ms.
- **Curves:** entering → `Curves.easeOutCubic` (or `Easing.emphasizedDecelerate`); exiting → `Curves.easeInCubic` (or `Easing.emphasizedAccelerate`); moving on screen → `Curves.easeInOutCubic`. Avoid `linear` except for loops/spinners.
- **Stagger:** 30–60 ms between list items, cap the total delay (e.g. only stagger the first 8–10 items).
- **Centralize** durations and curves in one `AppMotion` class (see `references/widget-architecture.md`), don't hard-code numbers everywhere.
- **Accessibility:** respect reduced motion: `MediaQuery.disableAnimationsOf(context)` → use `Duration.zero` or a simple fade.

## 5. Output checklist

Before returning code, confirm:

- [ ] Chose the lowest suitable step on the decision ladder, and said why in one line.
- [ ] Each animated part is a separate widget class; no `_buildX()` UI methods.
- [ ] Every file ≤ 250 lines (split with `part` if needed).
- [ ] All controllers/notifiers disposed; correct ticker mixin.
- [ ] Static children passed via `child:`; `const` used.
- [ ] No `setState` per frame, no `Opacity` in builders, no layout animation where a transform works.
- [ ] Durations/curves come from `AppMotion`; reduced motion respected.
- [ ] Package imports listed with a note to run `flutter pub add flutter_animate animations` if used.
