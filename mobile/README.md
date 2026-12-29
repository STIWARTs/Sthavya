# STHAVYA mobile

This is the Android app for STHAVYA.

It contains Supabase-backed registration, sign-in, sign-out and password recovery,
plus profile-aware driver/owner navigation. Marketplace functionality is added in
later milestones.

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

Build the debug APK with:

```bash
flutter build apk --debug
```
