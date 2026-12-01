# Animation Performance

## Contents
1. How a frame costs time
2. Rebuild less
3. Lay out less
4. Paint less
5. Expensive effects (saveLayer)
6. Lists
7. Stop work you can't see
8. Measuring
9. Review checklist

---

## 1. How a frame costs time

Each frame = build → layout → paint → raster (GPU thread). Budget: ~16 ms at 60 Hz, ~8 ms at 120 Hz. Animation jank comes from doing one of these phases for too much of the tree on every tick.

## 2. Rebuild less

- `*Transition` widgets and implicit widgets skip build entirely on each tick — they only update render objects.
- `AnimatedBuilder` / `ValueListenableBuilder` / `ListenableBuilder`: put everything static into `child:`.
- Never `_controller.addListener(() => setState(() {}))` in a big widget.
- Keep the controller in the smallest widget (see `widget-architecture.md`).
- `const` widgets are reused, not rebuilt.

```dart
// BAD: whole screen rebuilds 60x/sec
_c.addListener(() => setState(() {}));
return Scaffold(body: Opacity(opacity: _c.value, child: const BigTree()));

// GOOD: nothing rebuilds; only opacity changes on the render object
return Scaffold(body: FadeTransition(opacity: _c, child: const BigTree()));
```

## 3. Lay out less

- Animating `width`, `height`, `padding`, `margin`, or text size relays out the subtree every frame.
- Prefer `ScaleTransition`, `SlideTransition`, `Transform.translate/scale/rotate`, `FractionalTranslation` — they move pixels without layout.
- `AnimatedSize`/`SizeTransition` are fine for one-off expand/collapse; avoid them in loops or many list items at once.

## 4. Paint less

- `RepaintBoundary` gives a subtree its own layer, so its repaint doesn't repaint neighbors. Wrap: spinners, pulses, looping shimmer, animated charts, a moving card over a complex background.
- Don't wrap everything — each boundary costs memory. Use DevTools "Highlight repaints" to find what repaints.
- `CustomPainter`: pass the animation as `repaint:` (`super(repaint: animation)`) instead of rebuilding the painter, and implement `shouldRepaint` correctly.

```dart
class _WavePainter extends CustomPainter {
  _WavePainter(this.t) : super(repaint: t);
  final Animation<double> t;
  @override
  void paint(Canvas canvas, Size size) { /* use t.value */ }
  @override
  bool shouldRepaint(_WavePainter old) => old.t != t;
}
```

## 5. Expensive effects (saveLayer)

Costly when animated: `Opacity` widget (non-trivial child), `ShaderMask`, `ColorFilter`, `BackdropFilter`, `ClipPath`/`ClipRRect` with antialias on large areas, large blurred `BoxShadow`.

- Use `FadeTransition`/`AnimatedOpacity` (optimized) instead of `Opacity` in builders.
- For a fading image use `Image(opacity: animation)` or `FadeInImage`.
- Don't animate blur sigma; fade a pre-blurred layer instead.
- Prefer `ClipRRect` over `ClipPath`; `Clip.hardEdge` over `antiAlias` when edges are not visible.
- Animate shadow by cross-fading two static shadows or use `elevation` with `Material`/`AnimatedPhysicalModel`.

## 6. Lists

- Use `ListView.builder`/`SliverList.builder`, never build all items.
- Animate entrance once: track "already animated" indices or use `flutter_animate` with a capped delay (`delay: (index.clamp(0, 8) * 50).ms`).
- Give items stable `Key`s so animations don't restart on rebuild.
- `AnimatedList`/`SliverAnimatedList` for insert/remove animations.
- Avoid `shrinkWrap: true` with animated children inside scrolling parents.

## 7. Stop work you can't see

- Looping controllers keep ticking → stop them when hidden. `TickerMode(enabled: false)` mutes tickers in a subtree (`Offstage`, inactive tabs and routes below the top are muted automatically for `TickerProviderStateMixin`).
- Pause on app background:

```dart
late final _lifecycle = AppLifecycleListener(
  onHide: () => _c.stop(),
  onShow: () => _c.repeat(reverse: true),
);
// dispose: _lifecycle.dispose();
```

## 8. Measuring

1. `flutter run --profile` on a real device (debug mode is slow; emulator GPU is unreliable).
2. DevTools → Performance: look for red frames; check whether UI thread (build/layout) or raster thread (paint/effects) is slow.
3. Toggle "Highlight repaints" and "Performance overlay" (`showPerformanceOverlay: true` on `MaterialApp`).
4. Shader jank on first run: Impeller (default on iOS and modern Android) removes most of it; on Skia backends, warm up shaders.

## 9. Review checklist

- [ ] No per-frame `setState` on large widgets
- [ ] Static subtrees passed as `child:`
- [ ] Paint-only properties animated where possible
- [ ] No `Opacity`/blur/clip animated over big areas
- [ ] `RepaintBoundary` around continuous animations
- [ ] Loops stop when hidden/backgrounded
- [ ] Lists lazy, keyed, entrance animated once
- [ ] Verified in profile mode
