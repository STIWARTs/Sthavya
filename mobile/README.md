# STHAVYA mobile

This is the Android app for STHAVYA.

It contains Supabase-backed registration, sign-in, sign-out and password recovery,
profile-aware driver/owner navigation, and owner listing drafts.

## Run locally

```bash
flutter pub get
flutter test
flutter run \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

Start Supabase from the repository root first. Get the local anon key from
`supabase status`. Auth sessions and PKCE verifiers use platform secure storage.
The app displays a setup message if the Supabase dart-defines are missing.
Owner accounts can create, list, reopen and update incomplete DEMO listing drafts.
Start `supabase functions serve api --no-verify-jwt` in a separate terminal for
listing draft requests. Draft coordinates are entered as latitude and longitude;
photos and submission for review are added in later milestones.

Run the local owner listing-flow smoke test with:

```bash
flutter test integration_test/listing_draft_flow_test.dart -d <android-device-id> \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

Build the debug APK with:

```bash
flutter build apk --debug
```
