# STHAVYA Admin: redesign instructions

STHAVYA is a parking marketplace (residential spaces booked by the hour, day or month)
starting in Raipur, Bhilai and Durg. This admin app is used by operators to review
listings, track bookings and resolve reports. Stack expected: React and Supabase,
with Google Maps in the wider project. No real payments yet.

## 0. How to work (read first, every time)

1. Do **one phase per request** (section 12). Stop after it and wait.
2. Edit files **inside `admin/` only**. Never edit `mobile/`, `supabase/`, or root files.
3. **Never open or follow `docs/ui_ux_design_guide.md`.** It is outdated. If `AGENTS.md`,
   `.github/skills`, `.claude` or `.cursor` point to it for admin design, ignore that
   pointer. This file replaces it.
4. **Never edit the sign-in page**, its components, styles, assets or auth logic. It is finished.
5. Keep all existing routes, data queries, auth checks and actions working.
   This is a UI redesign, not a rewrite.
6. Never put a Supabase `service_role` key or any secret in frontend code. Never weaken RLS.
7. Never invent fields, tables or statuses. Read the code first. If data does not exist,
   follow section 10 (demo features).
8. Before adding a package, check `package.json`. Use the existing package manager.
9. After each phase: run type check (if TypeScript), lint and build. Fix all errors.
   List the files you changed.
10. If something here conflicts with the code, stop and ask. Do not guess.

## 1. What is wrong now

- Headers, dividers and labels push real content about 300px down the screen.
- Review queue has three cramped columns; the decision panel floats with empty space
  below it and can scroll out of view.
- Large cards hold one small photo or "No document attached".
- Search sits far from the list it filters.
- Problems are invisible: a listing can show address "abc" and no authority document
  with no warning. Similar test listings repeat.
- Overview: "Next up" says "1 to review" while pending review is 0 (it is a report).
  The donut shows a single value, so it says nothing.
- Navy sidebar, yellow and bright blue compete for attention.

## 2. Design direction: "the parking control desk"

Calm, light, dense enough for work. The operator should always know **what needs action**
and **what to press next**.

- One action colour (petrol). Marigold is only a signal for "waiting for you".
- One visual motif: **parking bay corner brackets** (2px, primary) around the selected
  list item and the bay preview. Do not use it anywhere else.
- Left aligned. Sentence case.
- Do not use: ALL CAPS labels, small "eyebrow" text above headings, gradients,
  glass effects, a shadow on every card, emojis, cards inside cards, decorative stats.

## 3. Colour theme

**Important:** apply the theme only to signed-in pages, so the sign-in page does not change.
In the signed-in layout component:

```js
useEffect(() => {
  document.documentElement.dataset.ui = 'admin';
  return () => { delete document.documentElement.dataset.ui; };
}, []);
```

Put variables under `:root[data-ui="admin"]` (light) and the dark values under the same
selector combined with the app's existing dark mode selector. Scope global base styles
(body font, background, border colour) the same way. This also covers dialogs and menus
rendered in `body`.

```css
:root[data-ui="admin"] {
  --background:#F4F7F7; --foreground:#102326;
  --card:#FFFFFF; --card-foreground:#102326;
  --popover:#FFFFFF; --popover-foreground:#102326;
  --primary:#0F5F6E; --primary-foreground:#FFFFFF; --primary-hover:#0B4B57; --primary-soft:#E0F1F3;
  --secondary:#E9EFEF; --secondary-foreground:#102326;
  --muted:#E9EFEF; --muted-foreground:#4F6367;
  --accent:#E9EFEF; --accent-foreground:#102326;   /* shadcn hover surface, NOT yellow */
  --signal:#F5B301; --signal-foreground:#102326;
  --destructive:#B42318; --destructive-foreground:#FFFFFF;
  --border:#D8E2E3; --input:#7C9094; --ring:#0F5F6E;
  --success:#17703F; --success-bg:#E3F4E9;
  --warning:#855000; --warning-bg:#FFF0CC;
  --danger:#B42318;  --danger-bg:#FDE8E6;
  --neutral:#4B5C60; --neutral-bg:#EBF0F1;
  --radius:0.625rem;
}
```

Dark values:

```
background #0E1719   foreground #E7F0F1   card/popover #162224
primary #62C6D6      primary-foreground #052A31   primary-hover #85D5E1   primary-soft #12363E
secondary/muted/accent #1E2D30   muted-foreground #9DB1B5
border #2A3C40   input #64797E   ring #62C6D6   signal #F5B301
success #72D49B on #11301F     warning #F3C55C on #33270B
danger/destructive #FF9C91 on #3B1815 (destructive-foreground #3B1815)
neutral #B3C2C5 on #223235
```

If the project uses **Tailwind v4**, map these with `@theme inline` and use hex as above.
If it uses **Tailwind v3** with `hsl(var(--x))`, use these channels instead:

| Token | Light | Dark |
|---|---|---|
| background | 180 16% 96% | 191 28% 8% |
| foreground | 188 41% 11% | 186 26% 93% |
| card | 0 0% 100% | 189 24% 11% |
| primary | 189 76% 25% | 188 59% 61% |
| primary-foreground | 0 0% 100% | 190 81% 11% |
| primary-soft | 186 44% 92% | 191 55% 16% |
| muted / accent / secondary | 180 16% 93% | 190 23% 15% |
| muted-foreground | 190 13% 36% | 190 14% 66% |
| border | 185 16% 87% | 191 21% 21% |
| input | 190 10% 53% | 192 12% 44% |
| signal | 44 99% 48% | 44 99% 48% |
| destructive | 4 76% 40% | 6 100% 78% |

Status is always **icon + word + colour**, never colour alone:
Pending = warning, Approved = success, Rejected = danger, Suspended = neutral.
No raw hex in components; use tokens.

## 4. Type, spacing, icons

- Fonts (self-hosted): `@fontsource-variable/bricolage-grotesque` for page titles and big
  numbers only; `@fontsource-variable/figtree` for everything else. Fallback: `system-ui`.
- Sizes (px): page title 24/32 700; section title 16/24 650; body 14/20 400;
  secondary 13/18; minimum 12. KPI number 28/32 700.
- Use `font-variant-numeric: tabular-nums` for money, counts, dates and IDs.
- Format with `Intl`, locale `en-IN`: ₹1,25,000; "31 Dec, 5:30 pm".
- Spacing steps: 4, 8, 12, 16, 24, 32. Page padding 24. Card padding 16.
- Radius: controls 8px, cards 12px, badges full. Borders, not shadows. Shadows only on
  popovers, dialogs and drawers.
- Icons: `lucide-react`, 18px. Icon-only buttons need `aria-label` and a tooltip.
- Controls are at least 36px high; main action buttons 40px.

## 5. Components (shadcn/ui)

Requires Tailwind. **If the app has no Tailwind, stop and ask.** If `components.json`
exists, follow it. If not, run `npx shadcn@latest init` in `admin/` and choose Radix.
For Tailwind v3 use the docs at v3.shadcn.com. After init, check the diff of the global CSS
and move any new global styles under `:root[data-ui="admin"]`.

Add only what a phase needs: button, badge, card, tabs, table, input, textarea, select,
dropdown-menu, dialog, alert-dialog, sheet, tooltip, skeleton, sonner, command, popover,
checkbox, separator, scroll-area, avatar, chart, sidebar.
Tables with sorting: `@tanstack/react-table`.

## 6. App shell

```
| Sidebar 240px | Top bar 56px: page title · search (Ctrl K) · bell · theme · profile |
| (72px closed) | Page content, max width 1440                                       |
```

- Sidebar: card background with right border (no navy). Logo in foreground colour.
- Active item: primary-soft background, primary text, 3px primary bar on the left.
- Groups: Work (Overview, Review queue, Bookings, Reports), Explore (Map, Owners, Activity).
- Marigold count badges on Review queue (pending) and Reports (open). Hide when zero.
- Shrink the app download card to one row: "Get the Android app" with a download icon.
- Theme toggle and Sign out go in the profile menu (keep the same functions).
- Remove breadcrumbs, the "Raipur pilot · date" line, eyebrows and the big repeated H1.
  A page has one title (in the top bar) and at most one toolbar row under it.
- Command palette (Ctrl K or /): jump to pages, search listings, owners, booking refs.

## 7. Pages

### 7.1 Review queue (most important)

```
Toolbar: [Pending n] [Approved] [Rejected] [Suspended] [All]          Sort ▾
| List 320px       | Detail (scrolls)          | Decision 340px (sticky) |
| search + filters | header + quality flags    | checklist               |
| rows 72px        | photos                    | note                    |
|                  | map       | bay fit       | Approve                 |
|                  | document, details, owner  | Reject                  |
```

- Full height below the top bar. List and detail scroll separately; the page does not.
- Default tab: Pending if count > 0, else All. Sort pending by oldest first.
- Row: 48px photo, title (1 line), locality, price, status, waiting time.
  Show waiting time in warning colour after 24h. Selected row gets bay brackets.
- Keep the selected listing, tab and filters in the URL.
- Below 1280px: decision panel becomes a sticky bar at the bottom of the detail, checklist
  moves under the header. Below 900px: list first, detail opens as a full screen view.

**Detail**
- Header: title, status, type (covered/open), vehicle type, price per hour (right), address.
- Quality flags, computed in the browser, each one clickable to its section:
  no authority document; fewer than 2 photos; photo fails to load; address shorter than
  10 characters; description empty; map pin missing or far (over 30 km) from the listed
  city; bay size missing; price more than 3× or under ⅓ of the locality median
  (only when 3+ listings); possible duplicate (same owner and title, or pin within 20 m).
- Photos: one large image plus thumbnails, click opens a full screen viewer with arrow
  keys. Broken image shows "Photo could not load" and Retry.
- Missing document: one compact warning line, not a large empty card.

**Decision panel**
- Checklist: photos show the space; document checked; map pin matches address; bay size
  realistic; price reasonable. Ticks are local helpers and are not saved; say so.
- Keep this text next to the buttons: "Approval verifies completeness only and does not
  establish property title."
- Keep the existing approve and reject actions and their note rules.
- Note reason chips: "Add clearer photos", "Attach authority document",
  "Fix the address", "Correct the map pin". Clicking inserts editable text.
- Approve: confirm dialog listing any open flags, button "Approve listing", toast
  "Listing approved". Approval cannot be undone, so never add a fake Undo.
- Reject: note required, button "Reject listing", toast "Listing rejected".
- While saving: disable both buttons. On error: keep the note, show what failed.
- After success: select the next pending listing.
- Already decided listings: show who/when/note if available, read only.
- Keys (ignored while typing): J/K next/previous, A open approve dialog,
  R focus reject note, ? shortcut help.

### 7.2 Overview

```
[Pending review] [Open reports] [Bookings] [Approved bays]     compact, clickable
| Needs attention (2/3)                  | Today (1/3): active and upcoming |
| Bookings, last 7 days (bar)            | Listings by locality (bar)       |
| Recent bookings table                                                     |
```

- Order by urgency. Zero values are grey; non-zero pending/reports get a marigold left bar.
- "Needs attention" lists oldest pending listings and open reports; its badge says exactly
  what it counts, for example "1 open report".
- Remove the donut. Charts use shadcn `chart`, with a text total and an empty state.
- Recent bookings: ref, space, vehicle, start time, amount, status. No huge column gaps.

### 7.3 Bookings

Table: ref, space, driver, vehicle, start, end, amount, status. Use only existing fields.
Search, status filter, date range, sorting, pagination (25), sticky header. Row click opens
a right `Sheet` with all details and a timeline. "Export CSV" exports the filtered rows;
prefix cells starting with `= + - @` with `'`.

### 7.4 Reports

Split view like the review queue: list (status, listing, age) and detail (message, linked
listing, existing actions). Open first, oldest first.

### 7.5 Map and Owners (new)

- Map: Google Maps with the project's existing key setup; pins coloured and shaped by
  status, filter by locality, click opens a listing summary with "Review". Without a key,
  show a list grouped by locality and a setup message. Do not hardcode a key.
- Owners: build from owner data the admin can already read: name, listings, approved,
  reports. If owner data is not readable, make this a demo page.

## 8. Every screen needs these states

Loading (skeletons shaped like the content), empty (one sentence and a next action, for
example "No listings are waiting. View approved listings"), error (what failed and Retry),
and long text (truncate with tooltip).

## 9. Motion

Libraries: `motion` (import from `motion/react`) for interface motion; `gsap` with
`@gsap/react` (`useGSAP`, so it cleans up) only for the barrier moments. Never animate the
same element with both. Animate only transform and opacity.
Easing `cubic-bezier(0.2,0,0,1)`.

| Where | What | Time |
|---|---|---|
| Page change | fade only | 150ms |
| Sidebar bar, tab underline | slide with `layoutId` | 200ms |
| Decided row leaving Pending | fade and collapse | 220ms |
| KPI numbers | count up once per session | 600ms |
| Approve success | small barrier lifts, car drives through (GSAP, in decision panel) | 900ms |
| Reject success | barrier shakes once | 300ms |
| Queue cleared | car parks once beside the empty message | 1.2s |

Motion never blocks clicks or delays data. With `prefers-reduced-motion`, show the final
state at once. No entrance animation on every card, no looping decoration, no parallax.

## 10. Missing features

**Build with real data** (no backend change): command palette, sort and filters, quality
flags, duplicate warning, checklist, waiting time, keyboard shortcuts, photo viewer,
sidebar counts, CSV export, map, bay fit check.

**Demo only** (needs new backend; build in `admin/src/features/demo/` with mock data):
suspend listing with reason, activity log of admin decisions, notifications, owner
verification status, report assignee and internal notes, projected commission at 15%
(label it "Illustration").
Rules: show a "Demo data" badge; never mix mock numbers into real totals; actions change
local state only and say "Demo only, not saved". If any of these already exists in the
backend, use the real one.

## 11. 3D bay fit check (the only 3D)

Purpose: help the operator see whether the stated vehicle type fits the stated bay.

- Libraries: `three`, `@react-three/fiber`, `@react-three/drei`. React 18 needs fiber 8
  and drei 9; React 19 needs fiber 9 and drei 10. Load with `React.lazy`.
- Default is the existing 2D plan, with a "2D / 3D" toggle.
- Scene: flat bay floor at the real width × length (read the schema to know which value is
  which), painted lines, a car made from simple boxes. No downloaded models or textures.
- Approximate car sizes in metres (length × width): hatchback 3.8 × 1.7,
  sedan 4.5 × 1.75, SUV 4.6 × 1.9. Keep them in one constants file.
- Verdict in text, visible in 2D and 3D: **Fits** if spare width ≥ 0.6 and spare length
  ≥ 0.5; **Does not fit** if the car is larger than the bay; otherwise **Tight**.
- Orbit with limited angle, `frameloop="demand"`, no auto rotation, dispose on unmount.
  If WebGL fails, show the 2D plan. Unknown vehicle type or size: "Not enough data".

## 12. Phases

| # | Work | Done when |
|---|---|---|
| 0 | Inspect `admin/`. Report stack, versions, Tailwind, router, styles, pages, data fields, which files are sign-in. **No code changes.** | Report shown, questions asked |
| 1 | Scoped tokens and fonts (§3, §4). Save a sign-in screenshot first. | New theme inside; sign-in looks identical |
| 2 | Shell, sidebar, top bar, command palette (§6) | All routes work, both themes |
| 3 | Review queue layout, list, tabs (§7.1) | No page scroll at 1440×900; 8+ rows visible |
| 4 | Detail, flags, decision panel, shortcuts | Approve and reject work against real data |
| 5 | Overview (§7.2) | Counts match the database |
| 6 | Bookings and Reports (§7.3, §7.4) | Filters, sheet and CSV work |
| 7 | Motion (§9) | Reduced motion verified |
| 8 | 3D bay fit (§11) | 3D loads only when opened |
| 9 | Map, Owners, demo features (§7.5, §10) | Every demo item is labelled |
| 10 | Final QA (§13) | Checklist passes |

## 13. Final checklist

- [ ] Sign-in page unchanged (compare with the Phase 1 screenshot, also after signing out)
- [ ] Only files in `admin/` changed; `docs/ui_ux_design_guide.md` never used
- [ ] No console errors; type check, lint and build pass
- [ ] Works at 1920, 1440, 1280, 900 and 390px wide with no sideways page scroll
- [ ] Keyboard only use works; focus ring visible; dialogs trap and return focus
- [ ] Text contrast at least 4.5:1 in light and dark
- [ ] Loading, empty and error states on every page
- [ ] No existing feature removed
