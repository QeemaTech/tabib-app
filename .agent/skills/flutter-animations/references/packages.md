# Packages: flutter_animate and animations

Only these two packages are allowed. Install: `flutter pub add flutter_animate animations`. Always check pub.dev for the latest stable versions; APIs below are for flutter_animate 4.x and animations 2.x.

## Contents
1. flutter_animate — when to use
2. flutter_animate — core API
3. flutter_animate — lists, loops, state-driven, scroll
4. animations — when to use
5. OpenContainer (container transform)
6. SharedAxis / FadeThrough with PageTransitionSwitcher
7. App-wide page transitions
8. Modals with FadeScale

---

## 1. flutter_animate — when to use

Use for: entrance effects, combined effects (fade + slide + scale + blur), sequences, shimmer, simple loops, list stagger, state-driven toggles. Avoid for: gesture-driven motion (use a controller), route transitions (use `animations`).

## 2. Core API

```dart
import 'package:flutter_animate/flutter_animate.dart';

const Text('Welcome')
    .animate()
    .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
    .slideY(begin: 0.2, end: 0);
```

- Effects run **in parallel** by default; each effect inherits delay/duration/curve from the previous one.
- `.then(delay: 100.ms)` starts the next effects after the previous ones finish (sequence).
- Common effects: `fadeIn/fadeOut`, `slide/slideX/slideY`, `scale/scaleXY`, `move`, `rotate`, `flip`, `blur`, `shimmer`, `shake`, `tint`, `saturate`, `custom`, `toggle`, `swap`, `listen`, `callback`.
- Reusable effect sets: define a `const List<Effect>` and pass `Animate(effects: myEffects, child: ...)` or `.animate(effects: myEffects)`.

```dart
abstract final class FxPresets {
  static final fadeUp = <Effect>[
    FadeEffect(duration: 300.ms, curve: Curves.easeOutCubic),
    SlideEffect(begin: const Offset(0, 0.15), end: Offset.zero, duration: 300.ms),
  ];
}
// usage
child.animate(effects: FxPresets.fadeUp);
```

- `blur` is expensive (saveLayer). Keep it on small widgets and short durations.
- `Animate.restartOnHotReload = true;` in `main()` helps during development.

## 3. Lists, loops, state-driven, scroll

**List stagger** (List<Widget> extension):
```dart
Column(
  children: [_Title(), _Subtitle(), _Button()]
      .animate(interval: 50.ms)
      .fadeIn(duration: 300.ms)
      .slideY(begin: 0.1, end: 0),
)
```

**Builder list** — cap the delay so far items don't wait forever:
```dart
itemBuilder: (context, i) => ItemTile(item: items[i])
    .animate(key: ValueKey(items[i].id))
    .fadeIn(delay: (i.clamp(0, 8) * 50).ms, duration: 250.ms)
    .slideX(begin: 0.05, end: 0),
```

**Loop**:
```dart
const Icon(Icons.favorite)
    .animate(onPlay: (c) => c.repeat(reverse: true))
    .scaleXY(end: 1.1, duration: 600.ms, curve: Curves.easeInOut);
```
Wrap loops in `RepaintBoundary`.

**State-driven** (`target` 0..1 animates forward/back when value changes):
```dart
Icon(Icons.star)
    .animate(target: isSelected ? 1 : 0)
    .scaleXY(end: 1.2, duration: 150.ms)
    .tint(color: Colors.amber);
```
Combine with `ValueListenableBuilder` so only the icon rebuilds.

**External controller**: `.animate(autoPlay: false, controller: myController)` or `onInit: (c) => ...`.

**Adapters** drive effects from something other than time: `ScrollAdapter(scrollController)`, `ValueNotifierAdapter(notifier)`, `ChangeNotifierAdapter`, `ValueAdapter`.

```dart
header.animate(adapter: ScrollAdapter(_scroll, begin: 0, end: 200))
    .fadeOut()
    .slideY(end: -0.3);
```

**Shimmer** (loading skeleton):
```dart
const _SkeletonBox()
    .animate(onPlay: (c) => c.repeat())
    .shimmer(duration: 1200.ms, color: Colors.white24);
```

## 4. animations — when to use

Material motion patterns:
- **Container transform** — a card/FAB/list item grows into a full page → `OpenContainer`.
- **Shared axis** — navigation with spatial/sequential relationship (onboarding steps, tabs in order) → `SharedAxisTransition`.
- **Fade through** — switching between unrelated destinations (bottom nav tabs) → `FadeThroughTransition`.
- **Fade (scale)** — dialogs, menus, FAB appearing → `FadeScaleTransition`, `showModal`.

## 5. OpenContainer

```dart
import 'package:animations/animations.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    return OpenContainer(
      transitionType: ContainerTransitionType.fadeThrough,
      transitionDuration: AppMotion.long,
      closedElevation: 1,
      closedShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      closedBuilder: (context, open) => _ProductCardClosed(product: product, onTap: open),
      openBuilder: (context, close) => ProductDetailPage(product: product),
    );
  }
}
```

Keep closed and open builders as separate widget classes. `closedColor`/`openColor` should match the widgets' backgrounds to avoid flashes.

## 6. SharedAxis / FadeThrough with PageTransitionSwitcher

```dart
class _TabBody extends StatelessWidget {
  const _TabBody({required this.index});
  final int index;

  static const _pages = [HomeView(), SearchView(), ProfileView()];

  @override
  Widget build(BuildContext context) {
    return PageTransitionSwitcher(
      duration: AppMotion.medium,
      transitionBuilder: (child, primary, secondary) => FadeThroughTransition(
        animation: primary,
        secondaryAnimation: secondary,
        child: child,
      ),
      child: KeyedSubtree(key: ValueKey(index), child: _pages[index]),
    );
  }
}
```

For steps: replace with `SharedAxisTransition(animation: primary, secondaryAnimation: secondary, transitionType: SharedAxisTransitionType.horizontal, child: child)`, and set `reverse: true` on the switcher when going back.

Note: the switcher rebuilds the incoming page; keep tab state with `PageStorageKey` or a controller if needed.

## 7. App-wide page transitions

```dart
ThemeData(
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: SharedAxisPageTransitionsBuilder(
        transitionType: SharedAxisTransitionType.horizontal,
      ),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
)
```

Also available: `FadeThroughPageTransitionsBuilder()`. Keep iOS on Cupertino to preserve swipe-back.

## 8. Modals

```dart
showModal<void>(
  context: context,
  configuration: const FadeScaleTransitionConfiguration(),
  builder: (context) => const _ConfirmDialog(),
);
```

`FadeScaleTransition(animation: controller, child: fab)` for showing/hiding a FAB or banner.
