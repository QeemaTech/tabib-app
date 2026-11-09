---
name: use-core
description: Finds and reuses lib/core shared code (theme, widgets, DI, routes, errors, assets) before creating duplicates. Use when adding shared helpers, theming UI, wiring routes/DI, or unsure where code belongs.
disable-model-invocation: false
---

# Use Core

Before creating anything shared:

1. Search `lib/core/` for existing theme, widgets, validators, toasts, image helpers, routes, DI, API, errors.
2. If used in **2+ features** → put it in `core/`. If feature-only → keep under that feature.
3. Prefer extending existing APIs over parallel ones.

## Map
| Need | Where |
|------|--------|
| Theme / text styles | `core/theme/` → `context.theme` |
| Image / SVG | `core/widget/custom_image_view.dart` |
| Loading | `core/widget/custom_loading.dart` |
| Asset paths | `core/utils/assets.dart` |
| DI | `core/di/` |
| Routes | `core/route_manager/` |
| API / Dio | `core/api/` |
| Failures / Result | `core/error_handling/` |
| Cache / keys | `core/cache_helper/` |

## Rule
Never duplicate a core helper inside `lib/feature/*/`.
