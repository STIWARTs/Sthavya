# STHAVYA UI/UX design guide

## Direction

Design a modern, crisp, trustworthy Android parking marketplace and web admin. Think of the polish of contemporary mobility and booking apps: clean slate-tinted canvases, crisp white cards with soft borders, bold electric-blue primary actions, uniform stroke icons, sharp custom SVG empty states and illustrations, shimmering skeleton loaders, and calm, purposeful micro-interactions.

Use **Material 3 as the accessible Android foundation** enhanced with modern UI component kits, shared semantic design tokens, custom typography, Lucide iconography, SVG graphics, and lightweight declarative motion. On the web admin, use **Tailwind CSS + shadcn/ui** so mobile and web share one unmistakable visual language. These are proposed design decisions for owner approval.

## Principles

1. **Lead with the task.** Put destination search first for drivers, listing status and upcoming bookings first for owners, and the review queue first for administrators.
2. **Show decision information early.** Display the selected time, hourly rate, estimated total, vehicle fit and straight-line distance before confirmation.
3. **Make status unmistakable.** Use soft tinted pill badges with an icon + clear label + color for draft, pending review, approved, paused, rejected and cancelled states.
4. **Keep one primary action per step.** Make primary buttons bold, tactile and high-contrast (`Search parking`, `Review booking`, `Submit for review`). Keep secondary actions visually quieter.
5. **Give people control.** Let users edit their search, step backward without losing inputs, and cancel eligible bookings after reviewing the consequence.
6. **Design for interruptions.** Preserve form drafts locally during navigation, show skeleton loaders while fetching, show clear inline retry states and handle slot conflicts gracefully.
7. **Use purposeful motion, never gimmicks.** Animate transitions, sheet openings, card reveals, button presses and loading states subtly (150–320 ms). Always honor system reduced-motion settings.
8. **Make truthful claims.** Mark demo records and no-payment bookings clearly. Schedule-based availability does not prove a bay is physically vacant. Never imply identity verification or a partnership without evidence.
9. **Include accessibility from the start.** Support text scaling, screen-reader labels, logical focus order, 48 × 48 dp touch targets and WCAG AA contrast. Never convey meaning through color alone.

## Recommended UI stack & component libraries

Use **one cohesive component family per platform** rather than mixing conflicting kits. Verify package compatibility with Flutter 3.50.4 / Dart 3.14.4 (and `material_ui`) and Node 24.24.0 LTS before installing each package.

### Android (Flutter)

| Layer | Recommended library | Why we use it |
| --- | --- | --- |
| **Component foundation** | `material_ui` + STHAVYA design-system components (or **`forui`** / **`shadcn_ui`**) | Provides modern pre-built inputs, search bars, sheets, cards, badges, steppers, dialogs and buttons instead of raw unstyled defaults. Adopt **at most one** extra component kit (`forui` fits touch-first consumer apps; `shadcn_ui` fits clean bordered cards/forms). |
| **Icons** | **`lucide_icons_flutter`** | Uniform 24 px stroke-weight icon pack matching `lucide-react` on the web admin. |
| **Typography** | **`google_fonts`** (or bundled `.ttf` assets for offline demos) | Clean geometric sans (`Plus Jakarta Sans` headings + `Inter` body/UI) with tabular numerals for prices (`₹30/hour`), distances and times. |
| **Motion & micro-interactions** | **`flutter_animate`** | Declarative, low-boilerplate entrance, stagger, slide, fade, scale and press animations on any widget. |
| **Skeleton loaders** | **`skeletonizer`** | Automatically converts real card/list widget trees into shimmering loading placeholders without maintaining duplicate fake layouts. |
| **Vector graphics & SVGs** | **`flutter_svg`** | Crisp brand mark, empty-state illustrations, status graphics and custom badges at any DPI. |
| **Hero motion (optional)** | **`lottie`** (or **`rive`**) | Lightweight vector animations for booking success checkmarks, empty states or onboarding. Keep assets small and use sparingly. |

### Admin web (React + TypeScript + Vite)

| Layer | Recommended library | Why we use it |
| --- | --- | --- |
| **Styling & tokens** | **Tailwind CSS v4** (`@theme` CSS variables) | Maps the exact STHAVYA colors, radii, spacing and typography tokens as reusable utility classes. |
| **UI component kit** | **`shadcn/ui`** (Radix UI primitives) | Copy-paste accessible components you own inside `src/components/ui/`: modern search bar, command palette (`Ctrl+K`), dialogs, sheets, badges, dropdowns, tabs and toast notifications. |
| **Icons** | **`lucide-react`** | Exact visual twin of `lucide_icons_flutter` on Android. |
| **Motion & transitions** | **`motion`** (formerly Framer Motion) | Smooth layout transitions, animated tabs, collapsible sidebar and modal/drawer choreography. |
| **Data tables** | **TanStack Table** | Fast sorting, filtering, pagination and column control for the review queue, bookings and reports. |
| **Forms & validation** | **React Hook Form** + **Zod** | Clean, type-safe inline validation for review/reject reasons and report resolutions. |
| **Charts** | **Recharts** | Clean overview cards and sparklines wired to the shared Tailwind color tokens. |

### SVG illustration & asset sources

Use consistent, license-safe vector graphics (tint accents to `#175CD3` / `#3B82F6` so they feel custom-built):
- **Icons:** Lucide (`lucide.dev`) — one stroke weight across mobile and web.
- **Empty-state & onboarding SVGs:** unDraw, Storyset, or minimal custom geometric SVGs matching our palette.
- **Micro-animations:** LottieFiles (simple checkmark/parking/empty-state JSON under ~50 KB each).
- **Avoid:** mixing filled icons, 3D clip art, harsh emojis and unstyled stock photos on the same screen.

## Visual system

Use these shared tokens across mobile (`SthavyaTheme` / `ThemeExtension`) and admin (`@theme` in CSS). Do **not** rely on `ColorScheme.fromSeed(...)` alone — Material 3's tonal generator washes out `#175CD3` into muted gray-blue. Set explicit color roles.

| Token | Value | Use |
| --- | --- | --- |
| `primary` | `#175CD3` | Primary buttons, active navigation, links, focus rings |
| `primaryHover` / `primaryPressed` | `#154EB3` | Pressed/hover state for primary actions |
| `primarySoft` | `#EFF4FF` | Active nav pill, selected filter chip, icon wells |
| `primaryBorder` | `#B2CCFF` | Selected card outlines and active search glow |
| `accent` | `#0EA5E9` | Subtle brand highlight in SVG graphics and charts |
| `background` | `#F8FAFC` | Screen canvas (soft slate tint so white cards pop) |
| `surface` | `#FFFFFF` | Cards, bottom sheets, search bar, form panels |
| `surfaceMuted` | `#F1F5F9` | Recessed fields, placeholders, segmented tracks |
| `text` | `#0F172A` | Headings, prices and primary body text |
| `textSecondary` | `#475569` | Supporting copy, subtitles and metadata |
| `textMuted` | `#64748B` | Captions, hints and inactive icons |
| `border` | `#E2E8F0` | Subtle card outlines, dividers and separators |
| `borderStrong` | `#CBD5E1` | Default input borders |
| `success` / `successSoft` | `#067647` / `#ECFDF3` | Approved, active, confirmed badges and text |
| `pending` / `pendingSoft` | `#B54708` / `#FFFAEB` | Pending review, awaiting action badges |
| `error` / `errorSoft` | `#B42318` / `#FEF3F2` | Errors, rejected, destructive actions |
| `neutralSoft` | `#F2F4F7` | Draft, paused and DEMO chips |

### Typography

- **Headings & brand:** `Plus Jakarta Sans` (SemiBold/Bold, tight `-0.02em` tracking on titles)
- **Body, forms & labels:** `Inter` (Regular/Medium/SemiBold)
- **Numbers (prices, distances, times, booking refs):** enable `FontFeature.tabularFigures()` / `tabular-nums` so columns and totals align cleanly.
- **Scale:**
  - Screen title: `24 sp` Bold (line height 1.25)
  - Section title: `18–20 sp` SemiBold (line height 1.3)
  - Card title: `16 sp` SemiBold (line height 1.35)
  - Body text: `15–16 sp` Regular (line height 1.45)
  - Supporting / labels: `13–14 sp` Medium (line height 1.4)
  - Badge / chip text: `12 sp` SemiBold (never below 11–12 sp)
- Allow system text scaling without clipping; bundle font assets or confirm offline fallback for reliable emulator/demo rendering.

### Spacing, radius & elevation

- **Spacing scale:** `4 / 8 / 12 / 16 / 20 / 24 / 32 dp`
- **Screen horizontal padding:** `16 dp` (`24 dp` on wide web/tablet layouts)
- **Radii:**
  - Chips & pill badges: `999 dp` (full pill)
  - Inputs & search bars: `14 dp` (or pill search bar on discovery)
  - Buttons: `12 dp` (height `48–52 dp` for comfortable thumb reach)
  - Cards & modals: `16 dp` with `1 dp` `#E2E8F0` border
  - Bottom sheets: `24 dp` top corners with centered drag handle
- **Elevation:** Prefer crisp `1 dp` borders plus ultra-soft shadows (`0 2px 8px rgba(15, 23, 42, 0.04)`) over heavy gray Material drop shadows.
- **Touch targets:** At least `48 × 48 dp` on Android. Aim for WCAG AA contrast (`>= 4.5:1` for normal text, `>= 3:1` for large text and UI icons).

## Motion & micro-interactions

Keep motion snappy, physical and calm — never sluggish or distracting.

| Interaction | Spec |
| --- | --- |
| **Button press feedback** | Subtle scale down (`0.97`) + ink ripple (`100 ms`, `easeOut`) |
| **Card / list entry** | Fade + tiny upward slide (`12 dp`, `240 ms`, `easeOutCubic`, `40 ms` stagger, max 5 items) |
| **Step wizard transitions** | Animated progress bar + horizontal cross-fade/slide (`260 ms`, `easeInOutCubic`) |
| **Tab / mode switch** | Animated pill indicator + smooth content cross-fade (`200 ms`) |
| **Filter chips & toggles** | Animated background/border tint + checkmark scale (`160 ms`) |
| **Loading state** | Shimmering `skeletonizer` cards instead of centered spinning wheels |
| **Booking / submit success** | Crisp animated SVG/Lottie checkmark (`450 ms`) with booking summary fade-in |
| **Sheet / modal presentation** | Smooth slide-up + subtle scrim fade (`250 ms`) |

**Accessibility rule:** Always check `MediaQuery.disableAnimationsOf(context)` (Android) and `prefers-reduced-motion` (web) and reduce or disable non-essential motion automatically.

## Signature component patterns

Build these reusable primitives once and reuse them across every milestone:

- **Modern search bar:** White `#FFFFFF` pill/rounded `14 dp` container, `#CBD5E1` hairline border turning `#175CD3` + subtle soft ring on focus, leading Lucide search icon, clear button when non-empty, trailing filter/tune icon button with active badge count.
- **Status pill badge:** Rounded full pill, soft tinted background (`successSoft`, `pendingSoft`, `errorSoft`, `neutralSoft`), matching icon (`14 dp`) + bold label (`12 sp`). Always include a clear `DEMO` badge on synthetic records.
- **Primary / secondary / destructive buttons:** `50 dp` height, `12 dp` radius, bold `15 sp` label, subtle press animation, inline loading spinner preserving button width (prevent double taps).
- **Dashboard summary & empty-state card:** Crisp white card with subtle `#E2E8F0` border, soft `#EFF4FF` icon well or custom SVG illustration, bold title, concise one-line helper text, and one clear primary button (never bare text floating on an empty white screen).
- **Multi-step form header:** Step counter (`Step 1 of 5`), animated horizontal progress bar in `#175CD3`, short step title, sticky bottom bar with quiet `Back` and bold `Continue` / `Save draft` actions.
- **Bottom navigation bar:** White surface with top `#E2E8F0` hairline, `#EFF4FF` active pill indicator, crisp Lucide icons, short 1-word labels.

## Navigation

Use one Android app with role-aware navigation:
- **Driver mode:** Bottom navigation with **Search**, **Bookings** and **Profile**.
- **Owner mode:** Bottom navigation with **Dashboard**, **Listings** and **Bookings**, plus a clear, pill-styled mode switcher in the app bar or profile area to return to driver search.
- Use a clean back action and step progress for details and multi-step forms.

The **admin web app** uses a collapsible sidebar for **Review queue**, **Bookings**, **Reports** and **Overview**, with a compact top bar containing search and operator menu. On narrow screens collapse it into a slide-over drawer.

## Driver journey

### Search

Place the modern destination search bar at the top with a clear label. Below it show compact date, start/end time and vehicle type selectors in a grouped white card. Search uses the destination rather than assuming the current location. Offer an animated **List | Map** segmented toggle for the same results. Default to list when the map cannot load. Keep the chosen time and vehicle visible when editing filters.

### Results

Each card shows a crisp photo (or tinted SVG parking placeholder), title, approximate locality, straight-line distance, hourly rate (`tabular-nums`), estimated total for the selected window, compatible vehicle icons/labels and a labelled availability pill. Include a `DEMO` pill on sample listings. Keep a clear `View details` action and readable map markers with selected states.

### Details and confirmation

Show photos, dimensions, operating hours, rules and the selected time window in clean white cards. Keep a sticky bottom bar displaying the total and the main **Review booking** action. The review screen repeats the bay, date, time and price breakdown with **Demo booking — no payment collected** beside the total and on success. Use **Confirm booking** for the final action.

On success, play a subtle animated checkmark, show the booking reference and QR, time and private access details for the participating driver. Include **View booking**. If the slot has been taken, explain that it is unavailable and offer **See other parking** while retaining the search. If the price changes, show the updated quote and ask for confirmation again.

### Booking history

Group **Upcoming** and **Past** bookings with a segmented filter. Show status pill, date/time and listing name on each card. Offer cancellation only when eligible and confirm it with a bottom sheet explaining the consequence. A cancelled booking remains visible in history.

## Owner journey

### Dashboard and listings

Replace plain empty screens with structured cards showing:
- Compact greeting header with mode switcher pill
- **Upcoming bookings** summary card (with clear empty state SVG before M12)
- **Listing status** overview and listing cards with tinted status pills (`Draft`, `Pending review`, `Approved`, `Paused`, `Rejected`, `Suspended`), locality, `DEMO` badge, and clear chevron/action Affordance
- Explain rejection reasons in a soft error-tinted callout card with an **Edit & resubmit** button
- Explain clearly when an existing reservation prevents a material listing change

### Listing form

Use **short visual steps** with an animated progress bar:
1. **Location** (locality, private address, coordinates / Raipur demo preset)
2. **Bay details** (title, description, open/covered cards, dimensions, compatible vehicle chips, private access instructions)
3. **Price & hours** (hourly rate, minimum duration, weekly schedule switches + time pickers)
4. **Photos** (up to 5 photos with thumbnail grid + optional synthetic attachment — M06)
5. **Review & submit** (summary cards, authority declaration checkbox, clear note that approval does not establish property title, `Submit for review` — M06)

Save a draft from any step, allow back navigation without losing inputs, and surface field errors inline next to the relevant inputs.

### Schedule and arrival

Show blocked periods and an **Add blocked time** sheet/action separately from existing bookings. Explain conflicts clearly when a requested block overlaps a reservation. For check-in, provide a labelled booking reference input and confirm the resulting status with clear visual feedback. Show checkout and no-show actions only when the lifecycle permits them.

## Admin review

Show a clean pending queue table (TanStack Table) with submission date, locality, status pill and owner reference, plus a modern search bar and filter pills. The detail view uses a two-column split: left side shows photos, dimensions, declared authority, operating hours and synthetic attachment; right side pins the **Approve** and **Reject** decision card with a required reason field. Explain the impact of suspension on new bookings and existing reservations. Use real counts in the overview cards and clear empty states with icons/SVGs.

## Screen states

| State | Expected experience |
| --- | --- |
| Loading | Shimmering `skeletonizer` cards matching the final layout — keep layout stable. |
| Empty search / listings | Custom SVG illustration, crisp title, short explanation and one clear primary button (e.g., change time/radius or add listing). |
| Offline or failed request | Preserve input, show a soft error card with icon, plain-language message and `Retry` button. |
| Invalid form | Highlight the field border in `#B42318` and show helper text directly beneath it. |
| Booking / save in progress | Disable repeat taps, show inline spinner inside the button while retaining request state. |
| Booking conflict | Explain availability changed in a clear card/sheet and return to the saved search. |
| Pending review | Soft amber pill + calm card explaining the listing awaits administrator review. |
| No map access | Show the list view smoothly with a subtle info banner and labelled sample destinations. |

## Realistic content and layout

Use synthetic Raipur examples and visibly label them `DEMO`. Use rupees with clear units such as `₹30/hour` and `₹60 estimated total`. Show the local date and time (`Asia/Kolkata`) where ambiguity matters. Describe availability as based on the selected schedule. Show approximate location in discovery and private access instructions only in the participating booking view. Avoid invented ratings, live occupancy claims and payment receipts.

On narrow phones, stack fields cleanly and keep the primary action reachable without covering content. On larger screens, use a readable maximum width and allow a map/list or table/detail split. Let text wrap at large font scales. Use real labels instead of placeholder-only fields.

## Example screen layout

```text
Search parking
╭──────────────────────────────────────────╮
│ 🔍  Where do you want to park?      [⚙] │
╰──────────────────────────────────────────╯
╭──────────────────────────────────────────╮
│ 📅 Today   ·  10:00 – 12:00   ·  Sedan  │
╰──────────────────────────────────────────╯
[ Search parking                          ]

Results                        [ List | Map ]
3 km radius · Sorted by distance

╭──────────────────────────────────────────╮
│ [ SVG / Photo ]  DEMO Covered Bay       │
│                  Raipur · 500 m line    │
│                  ₹30/hr · ₹60 total     │
│ [● Available] [Sedan]    View details → │
╰──────────────────────────────────────────╯
```

## Delivery and review

- **M01–M04:** Established initial shell, auth and navigation.
- **M05 (done, functional baseline):** Draft persistence works end to end; visual styling used default seed theme and single-scroll form.
- **UI Foundation upgrade (before/alongside M06):** Add explicit `SthavyaTheme` tokens (colors, typography, radii, shadows, status pills), choose and integrate the Flutter UI helper packages (`lucide_icons_flutter`, `flutter_animate`, `flutter_svg`, `skeletonizer`, `google_fonts`, and optionally `forui` or `shadcn_ui`), refresh the **Owner dashboard** with structured cards and role-aware bottom nav, and split **Add listing** into the multi-step wizard ready for M06's **Photos** and **Review & submit** steps.
- **M06–M07:** Build submission/media and the React admin (`Tailwind CSS v4` + `shadcn/ui` + `lucide-react` + `motion` + `TanStack Table`).
- **M08–M14:** Reuse the shared component primitives, skeleton loaders, SVG empty states and micro-interactions across discovery, quotes, booking, owner operations and admin reports.

For each screen, review primary action clarity, token fidelity, loading skeletons, empty/error states, reduced motion, text scaling and screen-reader labels. Test on a small Android screen and with slow or unavailable network responses. Update this guide whenever design decisions change.
