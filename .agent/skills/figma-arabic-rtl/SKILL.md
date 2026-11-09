---
name: figma-arabic-rtl
description: Adapts Arabic/RTL Figma designs to Flutter without hardcoding start/end alignment from the mock. Use when Figma is Arabic, RTL, or the user mentions easy_localization direction, Arabic design, or alignment/start/end from Figma.
disable-model-invocation: false
---

# Figma Arabic / RTL → Flutter

when the design in figma in arabic don't make a main aliement.start or end i will handle the localization by easy_localization

## Rule
Arabic Figma is a **visual** RTL mock. Do **not** copy its left/right packing into Flutter as `MainAxisAlignment.start` / `MainAxisAlignment.end` (or the same for `CrossAxisAlignment` / `TextAlign` driven by that mock). Locale + `easy_localization` set direction; Flutter mirrors logical layout.

## Do
- Strings: `.tr()` only — never hardcode Arabic (or English) copy from Figma as final UI text.
- Prefer layout defaults / `center` when the screen is centered; for text blocks use **logical** `TextAlign.start` so RTL/LTR both work.
- Padding/Insets: `EdgeInsets` symmetric or `EdgeInsetsDirectional` — never `EdgeInsets.only(left/right:)` or `Alignment.centerLeft/Right` taken from Arabic artboards.
- Back/chevron: use `Icon(Icons.arrow_back_ios_new)` (or equivalent) so Flutter mirrors; don’t bake a flipped SVG for RTL.
- App must already wrap with `EasyLocalization` + `locale` / `localizationsDelegates` (see `main.dart` / app widget).

## Don’t
- `MainAxisAlignment.start` / `.end` just because Figma shows content on the right (Arabic).
- `TextAlign.right`, `CrossAxisAlignment.end`, `Alignment.centerRight` copied from Arabic frames.
- `Directionality(textDirection: TextDirection.rtl)` around screens.
- Separate “Arabic widgets” vs “English widgets”.

## Quick map
| Figma (Arabic visual) | Flutter |
|----------------------|---------|
| Label on the right | `TextAlign.start` (RTL → right) |
| Row packed to the right | avoid `MainAxisAlignment.end`; use default/center or let `start` follow locale |
| left/right padding swapped in mock | `EdgeInsetsDirectional.fromSTEB` / symmetric |

## With other skills
Load with `figma-to-flutter-view` when implementing a Figma URL that is Arabic/RTL.
