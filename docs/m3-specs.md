# M3 Design Specs
M3 stands for Google's Material 3 Expressive, here are some specs we can use and incorporate to our quickshell project.
Note that we will use context7 mcp to scrape info.
Some examples of components are available as SCSS which can be translated to QML.

## Overall
Look into:
https://context7.com/websites/m3_material_io

## Components SCSS
Look into:
https://context7.com/material-components/material-web

Source code:
https://github.com/material-components/material-web

User might provide a local path to their cloned material-web components in SCSS.

## Animations

M3 uses a **spring-based** motion system. Springs are physics-based curves that feel natural and handle gestures, interruptions, and retargeting seamlessly. We approximate springs with cubic bezier curves in QML.

### Motion schemes

The physics system has two preset motion schemes: **Expressive** and **Standard**. The scheme is applied at the product level — it's not part of the token name. Swapping the scheme changes all tokens at once.

- **Expressive** — overshoots the final values to add bounce. Active when `animOvershootEnabled = true`.
- **Standard** — eases into the final values, no overshoot. Active when `animOvershootEnabled = false`.

### Spring tokens

M3 token format: `md.sys.motion.spring.[speed].[category]`
Our format: `spring[Speed][Category]`

Each spring has a paired recommended duration. Springs are **bidirectional** — the same spring applies for both enter and exit, expand and collapse.

#### Speed → component scale

Speed determines which spring to use based on the scale of what's being animated:

| Speed | Component scale | Examples |
|-------|----------------|----------|
| **Fast** | Small components | Switches, buttons, cards, tooltips, popups |
| **Default** | Partial-screen coverage | Bottom sheets, expanded nav rail, panels, modals |
| **Slow** | Full-screen | Full-screen transitions, large screen coverage |

#### Category → property type

| Category | Animates | Overshoots? | Examples |
|----------|----------|-------------|----------|
| **Spatial** | Position, rotation, size, rounded corners | Yes (Expressive), No (Standard) | Panel slide, card expand, tooltip offset |
| **Effects** | Color, opacity | Never | Scrim fade, color change, opacity transitions |

#### Expressive springs

| Speed | Category | Bezier curve | Paired duration |
|-------|----------|-------------|-----------------|
| Fast | Spatial | `0.42, 1.67, 0.21, 0.90` | 350ms |
| Default | Spatial | `0.38, 1.21, 0.22, 1.00` | 500ms |
| Slow | Spatial | `0.39, 1.29, 0.35, 0.98` | 650ms |
| Fast | Effects | `0.31, 0.94, 0.34, 1.00` | 150ms |
| Default | Effects | `0.34, 0.80, 0.34, 1.00` | 200ms |
| Slow | Effects | `0.34, 0.88, 0.34, 1.00` | 300ms |

#### Standard springs

| Speed | Category | Bezier curve | Paired duration |
|-------|----------|-------------|-----------------|
| Fast | Spatial | `0.27, 1.06, 0.18, 1.00` | 350ms |
| Default | Spatial | `0.27, 1.06, 0.18, 1.00` | 500ms |
| Slow | Spatial | `0.27, 1.06, 0.18, 1.00` | 750ms |
| Fast | Effects | `0.31, 0.94, 0.34, 1.00` | 150ms |
| Default | Effects | `0.34, 0.80, 0.34, 1.00` | 200ms |
| Slow | Effects | `0.34, 0.88, 0.34, 1.00` | 300ms |

Notes:
- Standard Spatial curves share the same bezier — they differ by duration.
- Effects curves are **identical** between Expressive and Standard — the scheme only affects spatial springs.

### Durations

#### Short (small utility transitions)
md.sys.motion.duration.short1	50ms
md.sys.motion.duration.short2	100ms
md.sys.motion.duration.short3	150ms
md.sys.motion.duration.short4	200ms

#### Medium (medium-area transitions)
md.sys.motion.duration.medium1	250ms
md.sys.motion.duration.medium2	300ms
md.sys.motion.duration.medium3	350ms
md.sys.motion.duration.medium4	400ms

#### Long (large expressive transitions, pair with Emphasized easing)
md.sys.motion.duration.long1	450ms
md.sys.motion.duration.long2	500ms
md.sys.motion.duration.long3	550ms
md.sys.motion.duration.long4	600ms

#### Extra Long (ambient, non-user-driven)
md.sys.motion.duration.extra-long1	700ms
md.sys.motion.duration.extra-long2	800ms
md.sys.motion.duration.extra-long3	900ms
md.sys.motion.duration.extra-long4	1000ms

### Legacy Easing

These are M2-era easing curves, still useful for specific path animations and non-spring cases.

#### General Usage Guide for Easing
Easing,Duration,Transition type
Emphasized,500ms,Begin and end on screen
Emphasized decelerate,400ms,Enter the screen
Emphasized accelerate,200ms,Exit the screen
Standard,300ms,Begin and end on screen
Standard decelerate,250ms,Enter the screen
Standard accelerate,200ms,Exit the screen

#### Easing types CSS
Emphasised, Emphasised decelerate, Emphasised accelerate
cubic-bezier(0.2, 0.6, 0, 1), cubic-bezier(0.05, 0.7, 0.1, 1.0), cubic-bezier(0.3, 0.0, 0.8, 0.15)

Standard, Standard decelerate, Standard accelerate
CSS cubic-bezier(0.2, 0.0, 0, 1.0),	cubic-bezier(0, 0, 0, 1), cubic-bezier(0.3, 0, 1, 1)

### Transitions
Transitions are short animations that connect individual elements or full-screen views of an app. They are fundamental to a great user experience because they help users understand how an app works. Well-designed transitions makes an experience feel high quality and expressive. They should be the top priority for a strong motion implementation.

These are six common transition patterns:
- Container transform
- Forward and backward
- Lateral
- Top level
- Enter and exit
- Skeleton loaders

#### Container transform

This pattern is used to seamlessly transform an element to show more detail, like a Card expanding into a details page.
Commonly used with: Cards, lists, image galleries, search boxes, sheets, FABs, and chips
Description: Persistent elements are used to seamlessly connect the start and end state of the transition. The most common persistent element is a container, which is a shape used to represent an enclosed area. It can also be an important element, like a hero image. Of all transition patterns, this one creates the strongest relationship between elements. It's also perceived to be the most expressive.

#### Forward and backward
This pattern is used for navigating between screens at consecutive levels of hierarchy, like navigating from an inbox to a message thread.
Commonly used with: Lists, cards, buttons, links
Description: A horizontal sliding motion indicates moving forward or backward between screens. Android and iOS have different default styles, Android uses a fade as screens slide. This reduces the amount of motion, since the screens don't have to slide the full width of the device.

#### Lateral
This pattern is used for navigating between peer content at the same level of hierarchy, like swiping between tabs of a content library.
Commonly used with: Tabs, carousels, and image galleries
Description: Lateral transitions use a sliding motion similar to a forward and backward pattern, but it does not use a fade or parallax effect. Instead elements are grouped and slide in unison, creating a strong peer relationship. This also hints at being able to gesturally swipe elements to navigate.

#### Top level
This pattern is used to navigate between top-level destinations of an app, like tapping a destination in a Navigation bar.
Commonly used with: Navigation bar, navigation rail, and navigation drawer
Description: The exiting screen quickly fades out and then the entering screen fades in. Since the content of top level destinations isn't necessarily related, the motion intentionally does not use grouping or persistent elements to create a strong relationship between screens.

#### Enter and exit
This pattern is used to introduce or remove a component on the screen. Components can enter and exit within the screen bounds, like a dialog appearing over an app. They can also enter and exit by crossing the screen bounds, like a navigation drawer or bottom sheet that slides on and off screen.
Commonly used with: FABs, dialogs, menus, snackbars, time pickers and tooltips
Description: Android components expand and collapse along the x or y axis as they enter and exit. Scale and z-axis motion is avoided since they imply elevation change, which doesn't match M3's reduced elevation model.

#### Skeleton loaders
This pattern is used to transition from a temporary loading state to a fully loaded UI.
Description: Skeleton loaders are UI abstractions that hint at where content will appear once it's loaded. They're used in combination with other transitions to reduce perceived latency and stabilize layouts as content loads.
Skeleton loaders have a subtle pulsing animation to indicate indeterminate progress. It starts at the top left of the screen and moves down to the bottom right.
Once content is loaded, it quickly fades in on top of the skeleton loader.

## Shapes
Refer to m3 shapes in `assets/shapes`
svg availables, easily useable in QML or with remade svg path.

Shapes are expressive elements of Material 3 that echo key visual attributes of M3 typography.
Use shape and type together for products to feel cohesive and polished.

## Fonts
**Roboto** is the default typeface for Android, and is used in the M3 typescale.
**Roboto Flex** is a variable font which adds more flexibility to typography. It has an extended range of weights, widths, and additional customizable attributes (like size-specific designs), and includes over 900 glyphs with support for Latin, Greek, and Cyrillic.
**Roboto Serif** is another variable font family, designed to create a comfortable reading experience. Minimal and highly functional, it can be used anywhere (even in app interfaces) due to its extensive set of weights and widths across a broad range of sizes.
**Roboto Mono** is a monospaced version of the classic Roboto design. Being monospaced means each letter has equal space, and letterforms are adjusted to properly fill the space.

### Matushell Font Configuration

| Token | Font Family | Status |
|-------|-------------|--------|
| `fontFamily` | `Google Sans` | Active - all body text |
| `fontFamilyMono` | `Google Sans Code` | Defined, not yet used |
| `fontFamilyNerd` | `JetBrainsMono Nerd Font` | Defined, not yet used |
| `fontFamilyIcon` | `Material Symbols Rounded` | Active - all icons |
| `fontFamilyFlex` | `Roboto Flex` | Defined, for large/flex fonts |

### Matushell Font Size Scale

All sizes in twos. 12px is minimum (metadata only), 14px is standard body.
All sizes scaled by `fontScale` setting (range 0-10, default 5 = 1.0x).

| Token | Base (px) | Usage |
|-------|-----------|-------|
| `fontSizeSm` | 12 | Metadata only (WiFi security, device details) |
| `fontSize` | 14 | Body text, labels, section titles |
| `fontSizeMd` | 16 | Emphasized text, component text |
| `fontSizeLg` | 18 | Panel titles |
| `fontSizeXl` | 20 | Hero labels |
| `fontSizeXxl` | 22 | OSD text |
| `iconSizeSm` | 16 | Standard icons, chevrons |
| `iconSize` | 18 | Device icons, signal icons |
| `iconSizeMd` | 20 | Medium icons |
| `iconSizeLg` | 24 | Large icons |
| `iconSizeXl` | 32 | Hero icons |

### Matushell Radius Scale

Default large radius is 18px. Scale 0 = sharp, scale 5 (default) = 1.0x, scale 10 = 2.0x.

| Token | Base (px) | Usage |
|-------|-----------|-------|
| `radiusTrack` | 4 | Slider tracks, progress bars |
| `radiusHandle` | 5 | Slider handles, scrollbar |
| `radiusSm` | 8 | Tooltips, text inputs |
| `radius` | 12 | Cards, buttons, rows |
| `radiusLg` | 18 | Panels, modals |
| `radiusPill` | 999 | Pills, always full round |

### AUR/Pacman Packages
extra/ttf-roboto
extra/ttf-roboto-mono
aur/ttf-roboto-serif
aur/ttf-roboto-flex
aur/ttf-google-sans
aur/ttf-google-sans-code-nf # requires --mflags --skipinteg
extra/ttf-material-symbols-variable