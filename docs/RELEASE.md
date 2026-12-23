# Releasing the Android app

The organizer app goes to Google Play. Players never install anything (the join page is on Firebase Hosting; see the end of this file).

App ID: **`com.pitchin.app`**. Version: `version:` in `pubspec.yaml` (`1.0.0+1` = name 1.0.0, code 1). **Bump the code (`+N`) for every upload**; Play refuses a code it has seen.

Steps 1–5 are one-time. For later releases, skip to [Every release](#every-release).

## 1. Create the upload key (once, by you)

The upload key proves a bundle comes from you. Google re-signs the app for users with its own **app signing key** (Play App Signing), so if you ever lose the upload key, Google can reset it. It's still a nuisance, so back it up.

Keep it **outside the repo**:

```sh
mkdir -p ~/keys
keytool -genkey -v -keystore ~/keys/pitch-in-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

It asks for a password and your name/organization (anything sensible). Then:

1. Copy `android/key.properties.example` to `android/key.properties` (gitignored) and fill in the path and password(s). For a `.jks` made this way, the key password is the same as the store password.
2. Back up `~/keys/pitch-in-upload.jks` **and** the password (a password manager is ideal). Never commit either.

Check it's picked up: `flutter build appbundle` (step 4) should print no warning, and

```sh
keytool -list -v -keystore ~/keys/pitch-in-upload.jks -alias upload | grep SHA1
```

shows the **upload SHA-1** you'll need in step 3.

## 2. Play Console: create the app

At [play.google.com/console](https://play.google.com/console) (one-time US$25 developer registration, plus identity verification):

1. **Create app:** name *Pitch In*, default language English (India) or English (US), **App**, **Free**. Accept the declarations.
2. **Play App Signing** is on by default for new apps. Leave it on.
3. Fill in **App content** (left menu, "Policy and programs → App content"). Answers are in [`docs/store/listing.md`](store/listing.md#app-content-answers):
   - Privacy policy: `https://pitchin-play.web.app/privacy`
   - App access: sign-in required. Explain how a reviewer gets in (see listing.md)
   - Ads: **No**
   - Content rating questionnaire
   - Target audience: **18+**
   - Data safety (the full form is in listing.md)
   - Account deletion URL: `https://pitchin-play.web.app/privacy#delete`
   - Government app, financial features, health: **No**
4. **Main store listing** (Grow → Store presence): copy, icon, feature graphic and screenshots from [`docs/store/`](store/).

## 3. Google Sign-In for the Play version (important)

Google matches the app to an **Android OAuth client by package name + SHA-1**. The debug key's client (docs/SETUP.md) doesn't cover Play builds, so without this **"Continue with Google" fails in the Play version**.

In [Google Cloud Console](https://console.cloud.google.com/) → APIs & Services → **Credentials** → Create credentials → OAuth client ID → **Android**, twice:

| Name | Package | SHA-1 from |
|---|---|---|
| Pitch In (upload) | `com.pitchin.app` | your upload key (step 1) |
| Pitch In (Play) | `com.pitchin.app` | Play Console → Test and release → **App integrity → App signing key certificate** |

The second SHA-1 only appears after the first upload (step 4). Users' installs are signed with it, so it's the one that matters most.

Also, on the **OAuth consent screen**, check the publishing status. In **Testing**, only listed test users can sign in. Click **Publish app** (to *In production*). With only `email`, `profile` and `openid`, Google doesn't need to verify the app.

Nothing changes in the app or in Supabase: Supabase checks the **Web** client ID, which stays the same.

## 4. Build and upload

```sh
flutter build appbundle --release --dart-define-from-file=env.json
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Before uploading:

- `env.json` must hold the production Supabase URL, the **publishable (anon)** key and the Web client ID. Never the `service_role` / secret key.
- `JOIN_BASE_URL` should be `https://pitchin-play.web.app` (or the real domain once it's registered), or the "Share link" button explains that links aren't set up.

In Play Console → Test and release → **Testing → Internal testing**: create a release, upload the `.aab`, add release notes (listing.md), and add yourself (and anyone helping) as testers by email. Open the opt-in link on your phone and install from Play.

## 5. Check the Play build, then go live

On a real phone, installed from the internal track:

- [ ] Continue with Google signs in (if not, step 3: the Play SHA-1 is missing or the consent screen is still in Testing)
- [ ] Games, Players, Group load; create a game; Share link opens the join page
- [ ] The app icon looks right on the home screen

Then **Production** → Create release → promote the same bundle (or upload it again). First reviews usually take a few days. Production may need closed testing first: new **personal** developer accounts must run a closed test with at least 12 testers for 14 days before production access. Play Console says if this applies to you.

## Every release

1. Bump `version:` in `pubspec.yaml` (always the `+N` code; the name when users should notice, e.g. `1.1.0+2`).
2. If there are migrations, push them first (`supabase db push --remote`) so the new app never meets an old database.
3. `flutter analyze` and `flutter test` pass.
4. `flutter build appbundle --release --dart-define-from-file=env.json`
5. Upload to Internal testing, check on a phone, promote to Production.

## The join page (web)

Not part of the Play release. After merging changes to the join page or `web/`:

```sh
flutter build web -t lib/main_join.dart --dart-define-from-file=env.json
firebase deploy --only hosting
```

## App icon

Masters: `assets/icon/icon.svg` (full icon) and `assets/icon/foreground.svg` (Android adaptive foreground), rendered to the PNGs next to them. After changing them, run `python3 tool/make_icons.py` (needs Pillow). It writes the Android launcher icons, the web icons and favicon, and `docs/store/icon-512.png`.

## Store screenshots

Made from the real app running on demo data (made-up names and numbers), so no real player shows up in the listing:

1. For each screen (`games`, `game`, `teams`, `players`, `group`), build `tool/screenshots/main.dart` with `--dart-define=SCREEN=<screen>`, install it on the emulator and capture it into `docs/store/screenshots/raw/<n>-<screen>.png`:
   ```sh
   flutter build apk --release --target-platform android-arm64 \
     -t tool/screenshots/main.dart --dart-define=SCREEN=games
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   adb exec-out screencap -p > docs/store/screenshots/raw/1-games.png
   ```
2. `python3 tool/screenshots/frame.py` adds the captions and writes the 1080×1920 images Play takes.

The demo build replaces the real app on the emulator (same package), so reinstall the real one afterwards.

