---
name: figma-to-flutter-view
description: Lean Figma MCP → Flutter View for provider_kingo. Use on figma.com URLs or design-to-code. For Arabic/RTL Figma, also apply figma-arabic-rtl.
disable-model-invocation: false
---

# Figma → Flutter (lean)

## Do
1. `get_design_context` once (URL → fileKey, nodeId).
2. Adapt to `context.appTheme` / `CustomImageView` / `Assets` / `.tr()`.
3. Commit assets under `assets/images|svgs`.
4. Prefer ≤3 files; screen name `.....View` under `lib/feature/{x}/presentation/`.
5. If Figma is Arabic/RTL → follow skill **figma-arabic-rtl** (no MainAxisAlignment.start/end from the mock; easy_localization handles direction).

## Don’t
- Extra MCP tools, React paste, hex/`Colors`/`TextStyle`, micro-widget files, status-bar chrome, fake data/domain for UI mocks.
