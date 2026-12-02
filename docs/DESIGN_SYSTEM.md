# Physio Prime — Design System (Flutter)

The web app's teal/cyan medical theme, implemented natively in Flutter. There is no
NativeWind/Tailwind in this app: every token lives in Dart, in
`lib/core/theme/app_theme.dart`.

- `AppColors` — brand, neutral, semantic and surface colors
- `AppSpacing` — 4/8 dp spacing scale
- `AppRadius` — corner radii
- `AppShadows` — light/dark elevation
- `AppTheme.lightTheme` / `AppTheme.darkTheme` — Material 3 theme data
- `themeModeProvider` (`lib/core/theme/theme_provider.dart`) — persisted
  `ThemeMode.light` / `dark` / `system`

---

## Color Palette

### Primary (Teal/Cyan)

| Token | Hex | Usage |
|---|---|---|
| `AppColors.primary50` | `#ECFEFF` | Page background tint |
| `AppColors.primary100` | `#CFFAFE` | Card backgrounds, subtle fills |
| `AppColors.primary200` | `#A5F3FC` | Borders, dividers |
| `AppColors.primary300` | `#67E8F9` | Dark-mode accents |
| `AppColors.primary400` | `#22D3EE` | Dark-mode primary |
| `AppColors.primary500` | `#06B6D4` | Primary buttons in dark mode |
| `AppColors.primary600` | `#0891B2` | Primary brand, buttons, links |
| `AppColors.primary700` | `#0E7490` | Pressed / dark accents |
| `AppColors.primary800` | `#155E75` | Dark text on light bg |
| `AppColors.primary900` | `#164E63` | Headings |
| `AppColors.primary950` | `#083344` | Near-black |

`AppColors.primary` is an alias for `primary600`.

### Neutrals

`AppColors.slate50` … `slate950` (`#F8FAFC` → `#020617`). Also aliased as
`neutral50` … `neutral900`.

### Semantic

| Name | Hex | Usage |
|---|---|---|
| `success` | `#10B981` | Confirmed, paid, completed |
| `warning` | `#F59E0B` | Pending, upcoming |
| `error` / `danger` | `#EF4444` | Cancelled, failed, destructive |
| `info` | `#0284C7` | Info banners |

Each has a matching `*Bg` tint (`successBg`, `warningBg`, `errorBg`, `infoBg`).

### Backgrounds

| Mode | Token | Value |
|---|---|---|
| Light | `mintBackgroundStart` | `#F4FBF9` |
| Light | `mintBackgroundMid` | `#F0FDFA` (scaffold) |
| Light | `mintBackgroundEnd` | `#E9F6F2` |
| Dark | `darkBackground` | `#090D16` (scaffold) |
| Dark | `darkSurface` | `#0F172A` |
| Dark | `darkCard` | `#1E293B` |
| Dark | `darkCardElevated` | `#26334D` |

Screens set `backgroundColor: isDark ? AppColors.darkBackground : AppColors.mintBackgroundStart`.
Full gradients are reserved for hero/brand blocks, e.g. the home hero card:

```dart
decoration: BoxDecoration(
  gradient: LinearGradient(
    colors: [const Color(0xFF0F172A), const Color(0xFF0E7490)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  borderRadius: BorderRadius.circular(28),
),
```

---

## Typography

Fonts come from `google_fonts` (no bundled font files):

| Role | Font |
|---|---|
| Headings / UI | `GoogleFonts.plusJakartaSans` |
| Body | `GoogleFonts.inter` |

The theme's `TextTheme` (`AppTheme._buildTextTheme`) is the source of truth:

| Material style | Size | Weight | Usage |
|---|---|---|---|
| `displayLarge` | 32 | w800 | Hero headlines |
| `displayMedium` | 26 | w700 | Page titles |
| `headlineLarge` | 22 | w700 | Section headers |
| `headlineMedium` | 18 | w700 | Card titles |
| `headlineSmall` | 16 | w600 | Subtitles |
| `titleLarge` | 16 | w600 | List titles |
| `titleMedium` | 14 | w600 | Labels |
| `titleSmall` | 13 | w600 | Secondary labels |
| `bodyLarge` | 15 | w400 | Body text |
| `bodyMedium` | 13 | w400 | Dense body text |
| `bodySmall` | 11 | w500 | Captions |
| `labelLarge` | 14 | w600 | Buttons |
| `labelMedium` | 12 | w500 | Meta text |
| `labelSmall` | 10 | w600 | Badges |

For one-off text, call `GoogleFonts.plusJakartaSans(...)` / `GoogleFonts.inter(...)`
directly, as the screens do — but prefer `Theme.of(context).textTheme` in new code.

---

## Spacing

`AppSpacing`:

| Token | Value |
|---|---|
| `xs` | 4 |
| `sm` | 8 |
| `md` | 12 |
| `base` | 16 |
| `lg` | 20 |
| `xl` | 24 |
| `xxl` | 32 |
| `xxxl` | 48 |

Presets: `AppSpacing.screenPadding` (20 h / 16 v), `horizontalScreen` (20 h),
`cardPadding` (16 all).

---

## Radius

| Token | Value | Usage |
|---|---|---|
| `AppRadius.sm` | 8 | Inputs, small cards |
| `AppRadius.md` | 12 | Buttons, medium cards |
| `AppRadius.lg` | 16 | Buttons, large cards |
| `AppRadius.xl` | 20 | Cards (default `AppCard`) |
| `AppRadius.xxl` | 24 | Sheets, modals |
| `AppRadius.pill` | 999 | Avatars, chips, search bar |

Use `AppRadius.lgRadius` etc. when a `BorderRadius` is needed.

---

## Shadows

`AppShadows.subtle(context)` and `AppShadows.elevated(context)` return
brightness-aware `List<BoxShadow>` — teal-tinted black in light mode, heavier
black in dark mode. `AppCard` uses `subtle` by default.

---

## Components (`lib/core/widgets/`)

### `AppButton`

Variants: `primary` (default), `secondary`, `outlined`, `ghost`, `destructive`
— also available as named constructors (`AppButton.outlined(...)` etc.).
Sizes: `sm` (40 dp), `md` (48 dp), `lg` (54 dp). Supports `icon`, `trailingIcon`,
`isLoading`, `isFullWidth` (default `true`), `width`.

It fires `HapticFeedback.lightImpact()` on press and disables itself while loading.

### `AppCard`

White (`darkCard` in dark mode) container with `AppRadius.xl`, 1.2 dp
`borderSubtle`/`darkBorder` border and `AppShadows.subtle`. Optional `onTap`
(ripple + optional hover elevation), `padding`, `color`, `border`,
`borderRadius`, `customShadows`.

### `AppBadge`

Variants: `primary`, `secondary`, `success`, `warning`, `error`, `info`,
`neutral`. Named constructors: `AppBadge.verified`, `AppBadge.homeVisit`,
`AppBadge.onlineVideo`. Optional `icon`, `isSmall`.

### `AppTextField`

Label + hint + optional `prefixIcon`/`suffix`, `validator`, `errorText`,
`obscureText`, `maxLines`, `enabled`, `onChanged`, `onSubmitted`. Styling comes
from `inputDecorationTheme`.

### `AppEmptyState`

`icon` (default `LucideIcons.calendarX`), `title`, `description`, optional
`buttonLabel` + `onButtonPressed`. Used for guest views and empty lists.

### `AppErrorState`

`title` (default "Unable to Load Content"), `message` (default clinical
connection wording), optional `onRetry`.

### `AppSkeleton`

`Shimmer`-based placeholder (`AppSkeleton`, `AppSkeleton.circular`,
`AppSkeletonDoctorCard`). Colors follow light/dark theme.

### `PhysioLoader`

Branded loader (`PhysioLoader`, `PhysioLoader.small`) built on `flutter_animate`;
used for full-screen and inline loading. Animations are paused under widget tests.

### Doctor card pattern

- Left: 64×64 rounded photo, "Prime" badge overlay
- Right: name (18, w600), specialty (14, `primary600`), rating, fees via
  `Formatters.formatINR`, mode chips
- Bottom: "Book Now" button

### Bottom navigation

Material 3 `NavigationBar` in `AppShell` (`lib/main.dart`):

| Tab | Icon | Route |
|---|---|---|
| Home | `LucideIcons.home` | `/` |
| Find | `LucideIcons.search` | `/doctors` |
| Bookings | `LucideIcons.calendar` | `/appointments` |
| Profile | `LucideIcons.user` | `/profile` |

Icons are 20 dp. Unselected `textSecondary` (light) / `slate400` (dark);
selected `primary700` (light) / `primary300` (dark). Labels come from
`navigationBarTheme`: selected `primary800` / `primary300`, unselected
`textSecondary` / `slate400`. Indicator: `primary100` (light) / `primary900` (dark).

---

## Iconography

`lucide_icons_flutter`, the same Lucide set as the web app:

```dart
import 'package:lucide_icons_flutter/lucide_icons.dart';

Icon(LucideIcons.search, size: 20, color: AppColors.primary600);
```

---

## INR Formatting

Use `Formatters` (`lib/core/utils/formatters.dart`) — never hand-rolled string math:

```dart
Formatters.formatINR(1500);   // "₹1,500"
Formatters.formatPaise(150000); // "₹1,500"
```

`Formatters` also has `formatDisplayDate`, `resolveMediaUrl` and `initials`.

---

## Safe Area

Use Flutter's `SafeArea` (or rely on `Scaffold` + `AppBar`) — there is no
`expo-safe-area` equivalent needed:

```dart
Scaffold(
  body: SafeArea(child: content),
)
```

Screens inside the tab shell are already wrapped; add `SafeArea` to screens
pushed as their own route. The bottom `NavigationBar` handles the home indicator,
but scrollables should end with extra bottom padding so the last item is not
hidden behind it.

---

## Accessibility Notes

- Text scaling: layouts use `Column`/`Wrap`/`Flexible`; avoid fixed heights
  around body text.
- Always pair icons with a text label or `Semantics(label: ...)`.
- Minimum tap target 48×48 — `AppButton` and `IconButton` already meet it.
- Contrast: body text uses `textMuted` (`#475569`) on white; do not use
  `textLight` for anything but hints.
