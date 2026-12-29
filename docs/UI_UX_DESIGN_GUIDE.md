# STHAVYA UI/UX design guide

## Direction

Design a calm, practical Android parking marketplace. A driver should be able to find a suitable bay, understand its price and reserve it with confidence. An owner should be able to submit a listing and manage its schedule without learning marketplace terminology. The web admin should make review decisions easy to understand and revisit.

Use Material 3 as the mobile foundation. Design for real streets, small screens, uneven connectivity and users who may be in a hurry. The visual system should feel familiar and dependable. These are proposed design decisions for owner approval.

## Principles

1. **Lead with the task.** Put destination search first for drivers, listing status and upcoming bookings first for owners, and the review queue first for administrators.
2. **Show the decision information early.** Display the selected time, hourly rate, estimated total, vehicle fit and straight-line distance before confirmation.
3. **Make status understandable.** Explain what approved, paused, pending and cancelled mean. Use text and icons alongside colour.
4. **Keep one primary action per step.** Use a clear action such as Search parking, Review booking or Submit for review. Keep secondary actions visually quieter.
5. **Give people control.** Let users edit their search, go back without losing inputs and cancel eligible bookings after reviewing the consequence.
6. **Design for interruptions.** Preserve form drafts locally during navigation, show retry actions and handle a booking becoming unavailable while the user is confirming.
7. **Make truthful claims.** Mark demo records and no-payment bookings clearly. Schedule-based availability does not prove a bay is physically vacant. Never imply identity verification or a partnership without evidence.
8. **Include accessibility from the start.** Support text scaling, screen-reader labels, logical focus order and large touch targets. Avoid meaning conveyed through colour alone.

## Visual system

Use the following starting tokens across mobile and admin. Confirm contrast for each actual foreground/background pairing during implementation.

| Token | Value | Use |
| --- | --- | --- |
| Primary | #175CD3 | Main actions, selected navigation and links |
| Text | #101828 | Headings and body text |
| Secondary text | #475467 | Supporting descriptions |
| Background | #F9FAFB | Screen background |
| Surface | #FFFFFF | Cards, sheets and forms |
| Border | #D0D5DD | Dividers and field outlines |
| Success | #067647 | Confirmed or approved text |
| Pending | #B54708 | Pending review text |
| Error | #B42318 | Errors and destructive actions |

Use a light theme first. Use Material typography with the platform font to avoid an extra font dependency. Start with 24 sp screen titles, 20 sp section titles, 16 sp body text and 14 sp supporting text. Allow system text scaling. Use a 4/8/12/16/24/32 dp spacing scale, 12 dp card corners and 16 dp screen padding. Prefer subtle borders and limited elevation. Use standard Material icons with labels where meaning may be unclear.

Target at least 48 × 48 dp interactive areas on Android. Aim for WCAG AA contrast, including 4.5:1 for ordinary text and 3:1 for large text. Test with TalkBack, enlarged text and keyboard navigation in the admin. Use visible focus indicators and accessible form labels on the web.

## Navigation

Use one Android app with role-aware navigation. For drivers, start with **Search**, **Bookings** and **Profile**. Owners can switch to an owner area with **Dashboard**, **Listings** and **Bookings**, then return to driver search. Keep the current area clear in the app bar. Use a back action for details and multi-step forms.

The admin web app uses a compact sidebar for **Review queue**, **Bookings**, **Reports** and **Overview**. On narrow screens collapse it into a menu. Keep review details and decisions close together.

## Driver journey

### Search

Place the destination field at the top with a clear label. Below it show date, start and end time, and vehicle type. Search uses the destination rather than assuming the current location. Offer map and list views of the same results. Default to list when the map cannot load. Keep the chosen time and vehicle visible when editing filters.

### Results

Each card shows a photo or a neutral placeholder, title, approximate locality, distance from destination, hourly rate, estimated total for the selected window, compatible vehicles and a labelled availability state. Display distance as straight-line distance. Use a DEMO label on sample listings. Use a clear details action and readable map markers with selected states.

### Details and confirmation

Show photos, dimensions, operating hours, rules and the selected time window. The main action is **Review booking**. The review screen repeats the bay, date, time and price calculation. State **Demo booking — no payment collected** beside the total and on success. Use **Confirm booking** for the final action.

On success, show the booking reference and QR, time and access details for the participating driver. Include **View booking**. If the slot has been taken, explain that it is unavailable and offer **See other parking** while retaining the search. If the price changes, show the updated quote and ask for confirmation again.

### Booking history

Group upcoming and past bookings. Show status, time and listing name on each card. Offer cancellation only when eligible and confirm it with a short explanation. A cancelled booking remains visible in history.

## Owner journey

### Dashboard and listings

Show upcoming bookings and listing status. Label drafts, pending review, approved, paused, rejected and suspended clearly. Give rejected submissions a reason and a path to edit. Explain when an existing reservation prevents a material listing change.

### Listing form

Use short steps for location, bay details, price and hours, photos, and review. Show progress and allow back navigation. Save a draft and surface field errors next to the relevant inputs. Ask for an authority declaration before submission. Explain that approval reviews the listing and does not establish property title.

### Schedule and arrival

Show a simple list of blocked periods and an **Add blocked time** action. Display existing bookings separately. Explain a conflict when a requested block overlaps a reservation. For check-in, provide a labelled booking reference field and confirm the resulting status. Show checkout and no-show actions only when the lifecycle permits them.

## Admin review

Show a pending queue with submission date, locality and owner reference. The detail view includes photos, dimensions, declared authority, operating hours and any synthetic attachment. Present **Approve** and **Reject** with a reason field. Explain the impact of suspension on new bookings and existing reservations. Use actual counts in the overview and clear empty states in tables.

## Screen states

| State | Expected experience |
| --- | --- |
| Loading | Keep the layout stable and show progress near the action. |
| Empty search | Explain that no matching bays were found and offer to change time or radius. |
| Offline or failed request | Preserve input, show a plain-language message and offer retry. |
| Invalid form | Identify the field and explain how to correct it. |
| Booking in progress | Prevent repeated taps and retain the request while retrying. |
| Booking conflict | Explain that availability changed and return to the saved search. |
| Pending review | Explain that the listing is awaiting an administrator. |
| No map access | Offer the list and labelled sample destinations for the demo. |

## Realistic content and layout

Use synthetic Raipur examples and visibly label them DEMO. Use rupees with clear units such as ₹30/hour and ₹60 estimated total. Show the local date and time with the time zone where ambiguity matters. Describe availability as based on the selected schedule. Show approximate location in discovery and private access instructions only in the participating booking view. Avoid invented ratings, live occupancy claims and payment receipts.

On narrow phones, stack fields and keep the primary action reachable without covering content. On larger screens, use a readable maximum width and allow a map/list split where useful. Let text wrap at large sizes. Use real labels instead of placeholder-only fields.

## Example screen layout

```text
Search parking
[ Destination or address                 ]
[ Date ] [ Start ] [ End ]
[ Vehicle type                            ]
[ Search parking                         ]

Results              [ List | Map ]
[ Filter ]                    3 km radius
[ Photo | DEMO Covered Bay                ]
[       | Raipur · 500 m straight-line    ]
[       | ₹30/hour · ₹60 estimated total ]
[       | Sedan · Available for selection ]
[ View details                           ]
```

## Delivery and review

- M01 establishes the Material theme and shell. It does not implement marketplace screens.
- M04 introduces navigation and account form patterns.
- M05–M07 apply the form, status and review patterns.
- M08–M11 apply discovery, quote and booking states.
- M12–M14 complete owner and admin flows and review the full journey.

For each screen, review the primary action, loading and error states, empty content, text scaling and screen-reader labels. Test the central journey on a small Android screen and with slow or unavailable network responses. Record usability findings and update this guide when decisions change.
