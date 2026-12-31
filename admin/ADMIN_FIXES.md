# STHAVYA Admin: fixes and real map

Follow the rules in section 0 of `ADMIN_REDESIGN.md`: edit `admin/` only, do not touch
the sign-in page, do not read `docs/ui_ux_design_guide.md`, do not change `supabase/`.
Do **one task per request**, then run lint and build, list changed files and stop.

## Task 1: real Google map (Map page)

The page shows only the fallback list. Build the real map.

**Key**
- First check how `admin/` is built and what the env variable is currently called.
- For Vite it must be in `admin/.env.local` as `VITE_GOOGLE_MAPS_API_KEY`, read with
  `import.meta.env.VITE_GOOGLE_MAPS_API_KEY`. If the name or location differs, tell me
  what to rename. The dev server must be restarted after a change.
- Never hardcode or log the key. Make sure `.env.local` is git-ignored. Add only the
  variable name to `.env.example`.

**Build**
- Use `@vis.gl/react-google-maps`: `APIProvider`, `Map`, `AdvancedMarker`. Do not use the
  deprecated `google.maps.Marker`.
- `Map` needs a `mapId`: `VITE_GOOGLE_MAPS_MAP_ID`, or `"DEMO_MAP_ID"` for now.
- The map container must have a real height, otherwise it renders blank.
- Layout: full height below the top bar, no page scroll. Left panel 360px with locality
  filter, status filter and listing list. The map fills the rest. Below 900px wide, map on
  top (50vh) and list below.
- Marker: small price pill ("₹29") coloured by status, with a status icon.
- Clicking a pin selects the row and scrolls to it; clicking a row pans to the pin.
- Selected pin shows a card: title, locality, price, status and a "Review" button that
  opens that listing in the review queue.
- Fit the map to the filtered listings. Default centre Raipur (21.2514, 81.6296).
- Listings at the same point get one pin with a count; its card lists all of them.
- Listings without coordinates are not pinned; show "N listings have no map pin".
- Match light and dark theme with the `colorScheme` prop.

**Errors** (always keep the list usable)
- No key: "Add VITE_GOOGLE_MAPS_API_KEY to admin/.env.local and restart."
- Script fails or `window.gm_authFailure` fires: "Google rejected the map key. Check the
  API and website restrictions in Google Cloud."

**Also:** reuse this map, small, for "Map pin" in the review detail.

**Done when:** pins appear for all listings with coordinates, pin and list stay in sync,
and removing the key shows the message without crashing.

## Task 2: review queue

- Photo viewer: maximum height 360px, `object-fit: contain`, neutral background. Map and
  bay fit must start within the first screen or just below it at 1440×900.
- Thumbnails are all blank. Find out why (no photo, bad URL, or storage permission) and
  report it. Show the first photo when one exists.
- Scroll the selected row into view and show the bay brackets on it.
- Vehicle types in sentence case: "Hatchback, sedan, SUV".
- When a listing accepts several vehicle types, show a bay fit verdict for each.
- Show waiting time only on pending listings.
- Move the "Shortcuts" button into the toolbar row.
- Replace native `<select>` elements with shadcn `Select` (here and on the Map page).

## Task 3: overview

- "Bookings, last 7 days" shows a developer message instead of a chart. Check whether the
  bookings table has created or start timestamps that the admin query does not select.
  If so, add them to the query and draw the chart. If not available, show
  "No booking dates to show yet" and tell me what is missing.
- Add the start time column to "Recent bookings", from the same data.
- "Listings by locality" shows 6 rows covering 8 of 18 listings. Show the top 5 and an
  "Other localities" row so the total is 18.
- The notification panel must show a "Demo data" badge if its items are mock data.
