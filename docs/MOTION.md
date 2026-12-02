# Physio Prime Mobile Motion System

Motion in this app is implemented with **`flutter_animate`** (widget-level
entrances) and **`shimmer`** (loading placeholders). There is no React Native /
Reanimated / Moti in the codebase.

Durations and delays are written inline at each call site, so this document
records the conventions the screens actually follow. If a third screen needs the
same sequence, prefer extracting it over copy-pasting.

---

## 1. Principles & Purpose

As a healthcare application, motion in Physio Prime serves three purposes:

1. **Guide Attention** — orient the user when navigating complex medical flows
   (booking dates and slots, payment summary).
2. **Confirm Actions** — immediate feedback after an action (booking success,
   profile save) via animation plus `HapticFeedback.lightImpact()` on buttons.
3. **Calm & Predictable** — a serene, medical-grade feel. Avoid elastic
   overshoot on fee summaries, forms and payment screens.

---

## 2. Durations, Curves & Delays

### Durations

| Token | Value | Usage |
|---|---|---|
| instant | 100 ms | Micro-feedback, toggle states |
| fast | 150 ms | Button press, chip selection |
| base | 250–300 ms | Component entrance, layout change |
| slow | 350–600 ms | Page entrance, hero reveals |

### Curves

| Name | Curve | Usage |
|---|---|---|
| enter | `Curves.easeOutCubic` | Entrances |
| exit | `Curves.easeInCubic` | Exits |
| move | `Curves.easeInOutCubic` | Layout movement |
| celebrate | `Curves.elasticOut` | Success icon only (booking confirmation) |
| pop | `Curves.easeOutBack` | Logo/scale-in on splash |

`flutter_animate`'s default curve is used for most `fadeIn` calls; pass `curve:`
only when the motion needs a specific feel.

### Stagger

Lists stagger by index, capped in practice by only animating visible items:

```dart
.animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.04)
```

- `index * 50 ms` — doctor cards, blog cards
- `index * 70 ms` — home condition grid
- Multi-block screens use fixed offsets instead: `50.ms`, `100.ms`, `150.ms`

Keep the total lead-in under ~400 ms; long cascades feel slow on mid-range
Android devices.

---

## 3. Patterns in Use

### Entrance (fade + rise)

```dart
widget
    .animate()
    .fadeIn(delay: 50.ms, duration: 300.ms)
    .slideY(begin: 0.08, curve: Curves.easeOutCubic)
```

`slideY(begin: 0.04)` for list rows, `0.05`–`0.08` for cards and sections,
`0.2` for splash text.

### Hero / splash reveal

`splash_screen.dart`: logo fades in over 600 ms with `scale(begin: 0.8,
curve: Curves.easeOutBack)`, then title (`delay: 200.ms`), subtitle
(`350.ms`) and loader (`450.ms`).

### Success emphasis

`booking_success_screen.dart`: check icon `scale(duration: 400.ms,
curve: Curves.elasticOut)`, copy fades in at `150.ms` / `200.ms`. Elastic
overshoot is acceptable **only** here.

### Loading

- **Skeletons** — `AppSkeleton` uses `Shimmer.fromColors` between
  `baseColor`/`highlightColor` (theme-aware). No layout measurement, no rebuild
  per frame.
- **Loaders** — `PhysioLoader` pulses with
  `.animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: 0.85,
  end: 1.15, duration: 1200.ms)` (`800.ms` for the small variant), then fades
  in over 400 ms.
- Animations are **disabled under widget tests**
  (`isTest ? null : (controller) => controller.repeat(reverse: true)`) because a
  repeating controller keeps `pumpAndSettle` from settling.

### Transitions between routes

Splash and permissions use `CustomTransitionPage` fades; other routes use
`go_router` default `MaterialPage` transitions. No Hero animation is registered.

---

## 4. Accessibility & Reduced Motion

Current state: **not implemented.** No widget checks
`MediaQuery.disableAnimations` / `accessibleNavigation`, and there is no global
`MOTION_ENABLED` flag.

When reduced motion support is added, it should:

- Skip `slideY`/`scale` and keep a short `fadeIn` (or no animation).
- Drop stagger delays to zero.
- Stop the looping `PhysioLoader` pulse and show a static mark.
- Suppress haptics.

Until then, keep entrances short (≤ 300 ms) and avoid motion that is the only
signal that something happened.

---

## 5. Adding New Motion

1. Use `flutter_animate` — do not add another animation package.
2. Animate on mount or on state change; never animate on every rebuild.
3. Cap list stagger as shown above.
4. Add a `duration`/`delay` that matches the tables in section 2.
5. If the widget loops forever, guard it for tests the way `PhysioLoader` does.
