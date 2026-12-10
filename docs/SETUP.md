# Setup: Google sign-in for organizers

One-time setup so "Continue with Google" works. Players never sign in, so none of this affects the join link.

App ID (Android package / iOS bundle): **`com.pitchin.app`**

## 1. Google Cloud: OAuth clients

In [Google Cloud Console](https://console.cloud.google.com/) → your project → **APIs & Services**:

1. **OAuth consent screen:** app name *Pitch In*, your support email, scopes `email`, `profile`, `openid`. While it's in *Testing*, add your Google account as a test user.
2. **Credentials → Create credentials → OAuth client ID → Web application.**
   Name it `Pitch In (Supabase)`. No origins or redirect URIs are needed for native sign-in.
   Copy the **client ID**: this is `GOOGLE_WEB_CLIENT_ID`.
3. **Credentials → Create credentials → OAuth client ID → Android.**
   - Package name: `com.pitchin.app`
   - SHA-1 of your **debug** key:
     ```sh
     keytool -list -v -alias androiddebugkey -storepass android -keypass android \
       -keystore ~/.android/debug.keystore | grep SHA1
     ```
   - Later, add another Android client with the **release / Play App Signing** SHA-1 (Play Console → Setup → App signing).

   The app never uses the Android client ID directly; Google matches it by package name + SHA-1. If they don't match, sign-in fails with a `clientConfigurationError`.

## 2. Supabase: enable Google

Dashboard → **Authentication → Sign In / Providers → Google**:

- Enable it.
- **Client IDs:** paste the **Web** client ID (step 1.2).
- Client secret: not needed for native sign-in.

## 3. Local config

Add the Web client ID to `env.json` (gitignored):

```json
{
  "SUPABASE_URL": "...",
  "SUPABASE_ANON_KEY": "...",
  "GOOGLE_WEB_CLIENT_ID": "1234567890-abc.apps.googleusercontent.com"
}
```

Run with `flutter run --dart-define-from-file=env.json` (the VS Code launch configs already pass it).

## 4. Database

Push the migrations if you haven't yet (sign-in checks `group_admins` to decide between setup and Games):

```sh
supabase link --project-ref <your-project-ref>
supabase db push
```

## 5. Player join page (Flutter web, Firebase Hosting)

The join page is a separate web entry point, `lib/main_join.dart`. Players aren't signed in; it only uses the anon key and the public database functions (`get_join_page`, `join_game`, `drop_out`, `claim_payment`).

Run it locally:

```sh
flutter run -d chrome -t lib/main_join.dart --dart-define-from-file=env.json
# then open http://localhost:<port>/join/<game id>
```

Deploy (hosting config is in `firebase.json`; the Firebase project ID is in `.firebaserc`):

```sh
flutter build web -t lib/main_join.dart --dart-define-from-file=env.json --release
firebase deploy --only hosting
```

The live site is `https://pitchin-play.web.app` (Firebase project `pitchin-play`). If you're signed in to several Google accounts in the Firebase CLI, add `--account <the owner account>` to the deploy. Set `JOIN_BASE_URL` in `env.json` to the hosting address (later the real domain) and restart the organizer app, so announcements and reminders carry the link.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| "Google sign-in isn't set up yet" | `GOOGLE_WEB_CLIENT_ID` missing from `env.json`, or app not started with `--dart-define-from-file=env.json` |
| `clientConfigurationError` | No Android OAuth client for `com.pitchin.app` with this machine's debug SHA-1 |
| Google picker works, then an error | Google provider disabled in Supabase, or the Web client ID isn't in its Client IDs list |
| Stuck on "Couldn't load your group" | Migrations not pushed, or offline |
| Join link opens a blank page / 404 | Built without `-t lib/main_join.dart`, or deployed before `flutter build web` |
| Join page blank, console says "Missing Supabase config" | Built without `--dart-define-from-file=env.json` |
| Join page says "Couldn't load the game" | Offline, or the join migration isn't pushed |
