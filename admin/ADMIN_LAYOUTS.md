# STHAVYA Admin: two layouts and a switcher

Build **Layout A (Sidebar)** and **Layout C (Top bar)**, then a switch in the profile menu.
The attached screenshots of A and C are the visual reference for placement. Keep the
current theme tokens, all routes, data, the theme picker and the snow globe.

Rules: edit `admin/` only, never touch the sign-in page, never read
`docs/ui_ux_design_guide.md`. Do one phase per request, run lint and build, list the
changed files and stop.

## Shared structure (set up in Phase 1)

- One `AppShell`. Pages must not know which layout is active.
- One navigation config (label, icon, route, badge) used by both layouts.
- Shared parts, written once: `SearchButton` (opens Ctrl K), `NotificationBell`,
  `ProfileMenu`, `ThemePicker`, `<sthavya-winter>`.
- Keep this tree, so switching layout does not remount the page or lose typed text:

```jsx
<div data-layout={layout} className="shell">
  {layout === 'sidebar' ? <Sidebar /> : <TopBar />}
  <main><Outlet /></main>
</div>
```

  `.shell` is a row for `sidebar` and a column for `topbar`. (Use the current router's
  equivalent of `Outlet`.)
- Page titles move **into the page**: one `PageHeader` (title, 24px bold, plus that page's
  toolbar). No layout shows the title.
- Set `--shell-top` to `0px` in sidebar layout and `60px` in top bar layout. Full height
  pages (Review queue, Map) use `height: calc(100dvh - var(--shell-top))`.
- Mount only one `<sthavya-winter>` at a time.

## Phase 1: Layout A (Sidebar), complete

Remove the current top bar. Sidebar 240px, full height, `--sidebar*` tokens. Top to bottom:

1. Logo and collapse button.
2. Search button with "Ctrl K".
3. All current nav items in the Work and Explore groups.
4. Spacer. Then snow globe, Theme button, "Get the Android app".
5. Profile row: avatar, name, notification bell. The avatar or name opens `ProfileMenu`
   upwards.

Collapsed (72px): icons with tooltips for search and nav, bell with dot, avatar, compact
globe, palette icon and download icon. If the screen is short, the nav list scrolls and the
bottom items stay visible.

Below 900px wide: a slim header with menu button, logo and bell; the sidebar opens as a
drawer.

**Done when:** no top bar on desktop; every page has one title; Review queue and Map fill
the height with no page scroll at 1440×900; every theme works.

## Phase 2: Layout C (Top bar)

No sidebar. One bar, 60px high, sticky, using `--sidebar*` tokens.

- Left: logo.
- Tabs: Overview, Review queue, Bookings, Reports (with badge), Map, **More** (Owners,
  Activity, Get the Android app).
- Right: search icon, snow globe, theme palette icon, bell, avatar (`ProfileMenu`).
- Active tab: bold with a 3px `--signal` line under it.
- Snow globe: `sthavya-winter { width: 52px; margin: 0 }`. Its compact mode turns on
  by itself. Do not edit `sthavya-winter.js`.
- Theme popover opens downwards.
- From 900 to 1199px, move Map and Reports into More. Below 900px use the same header and
  drawer as Layout A.

To test this phase, set the default layout to `topbar`, then set it back to `sidebar`.

**Done when:** nothing overlaps at 900, 1200, 1440 and 1920px; full height pages subtract
60px; all pages are reachable.

## Phase 3: switcher in the profile menu

In `ProfileMenu` (same component in both layouts), above Sign out:

```
Layout
(•) Sidebar
( ) Top bar
```

- Use shadcn `DropdownMenuLabel` and `DropdownMenuRadioGroup`, each with a small icon.
- Save in `localStorage` key `sthavya-admin-layout` (inside try/catch). Values
  `sidebar` (default) or `topbar`; ignore anything else. Read it before the first paint.
- Switching applies at once and keeps the current page, filters, selected listing and
  typed notes.
- Add "Layout: Sidebar" and "Layout: Top bar" to the Ctrl K palette.
- On phones, hide the Layout option (both layouts look the same there).

**Done when:** switching works from both layouts, survives a refresh, a note typed in
Review queue is still there after switching, and sign-in looks unchanged.
