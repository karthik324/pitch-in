# Play Store listing: Pitch In

Copy-paste text for Play Console, plus the answers for the App content forms. Assets are in this folder (`icon-512.png`, `feature-graphic.png`, `screenshots/`). Keep these in sync with `web/privacy.html` if the app's data use changes.

## Store listing

**App name** (max 30): `Pitch In`

**Short description** (max 80):

> Run your weekly football game: who's in, backups, who's paid and fair teams.

**Full description** (max 4,000):

> Pitch In is for the person who books the turf. Your pickup football game, without the WhatsApp chaos.
>
> **Share one link, see who's in**
> Create the game (turf, time, cost, format) and post the link in your group. Players tap it, enter their name once and pick a position. No app to install and no account. The list fills up live.
>
> **Backups, sorted**
> Slots are always even. Extra players join the backup list. If someone drops out and there's one backup, they're swapped in automatically. With several, you pick who gets the slot, and Pitch In writes the WhatsApp message to send them.
>
> **Know who's paid**
> The share per person is worked out for you. Players tap "I've paid", you confirm, and one tap copies a polite reminder for everyone who hasn't paid. A dropout still owes their share unless someone takes their slot. Pitch In only tracks payments; people pay you however they already do.
>
> **Fair teams in one tap**
> Rate your players privately (only you see ratings). Pitch In tries every possible split, balancing skill and positions, and mixes things up so teams aren't the same every week. Share the lineup as an image or text.
>
> **Results and stats**
> Save the score after the game. Ratings learn from results over time, and each player's sheet shows games played, wins, draws, losses and their streak.
>
> **Private by design**
> Phone numbers and skill ratings are visible only to you, the organizer, enforced by the database, not just hidden in the app. No ads, no tracking, and your data is never sold.
>
> Sign in with Google to organize. Players never need to sign in.

**Category:** Sports. **Tags:** pickup football, team organizer (pick the closest Play offers).

**Contact email:** pitchin.dev@gmail.com. **Website:** https://pitchin-play.web.app. **Privacy policy:** https://pitchin-play.web.app/privacy

**Release notes for 1.0.0:**

> First release: create games and share a join link, backups and dropouts, payment tracking, balanced teams with a shareable lineup, results and player stats.

## Graphics

| Asset | File | Spec |
|---|---|---|
| App icon | `icon-512.png` | 512×512 PNG; Play rounds the corners |
| Feature graphic | `feature-graphic.png` | 1024×500, from `feature-graphic.html` |
| Phone screenshots | `screenshots/1-games.png` … `5-group.png` | 1080×1920, captioned; demo data only (never real players' names or numbers). Upload in this order |

## App content answers

### App access

**All or some functionality is restricted.** Instructions for reviewers:

> Tap "Continue with Google" and sign in with any Google account. No invitation or test credentials are needed. The first sign-in asks for a name, phone number and group name (any values work), then opens the app. Players join games through a web link (Games → Share link), which needs no sign-in.

### Ads

No, the app has no ads.

### Content rating (IARC questionnaire)

- Category: **Utility, Productivity, Communication or Other** (it's an organizer tool; there's no gameplay).
- Violence, sexuality, language, controlled substances, gambling: **No** to all.
- Users can interact or exchange content: **No** user-to-user messaging. The app shows players' names and positions in a game, and the organizer shares messages through WhatsApp, outside the app. If asked about sharing personal info: phone numbers are visible only to the organizer.
- Shares the user's location: **No**. Digital purchases: **No**.

Expected rating: Everyone / PEGI 3 / IARC 3+. Target audience is still 18+ (below).

### Target audience and content

- Age groups: **18 and over** only (the privacy policy says it's not meant for under-18s).
- Appeals to children: **No**.

### Data safety

**Overview**

| Question | Answer |
|---|---|
| Does the app collect or share any required user data types? | **Yes** |
| Is all user data encrypted in transit? | **Yes** (HTTPS only) |
| Do you provide a way for users to request that their data is deleted? | **Yes**: in the app (Group → Delete account) and by email |
| Account deletion URL | https://pitchin-play.web.app/privacy#delete |

**Sharing:** **No** data is shared. Supabase and Firebase Hosting are service providers acting for Pitch In, which Play doesn't count as sharing.

**Data collected** (none of it is processed ephemerally; none of it is used for ads, analytics, marketing or personalization):

| Data type | Collected | Required? | Purposes |
|---|---|---|---|
| Personal info → **Name** | Yes | Required | App functionality, Account management |
| Personal info → **Email address** | Yes (from Google sign-in) | Required | Account management |
| Personal info → **Phone number** | Yes (the organizer's own, and players' numbers the organizer enters) | Required for the organizer; optional for players added by hand | App functionality |
| Personal info → **Other info** | Yes: private skill ratings | Optional | App functionality |
| App activity → **Other user-generated content** | Yes: games, teams, scores, who's in, payment status | Required | App functionality |

Not collected: location, financial info (Pitch In stores only a paid / not-paid flag, never card, bank or UPI details), contacts, photos, messages, app activity analytics, crash logs, device IDs.

Players who join through the web link aren't users of the Android app, but their details end up in it. They're covered by the same privacy policy, which explains how they can ask for deletion.

### Other declarations

- Government app: No. Financial features: None. Health: None. News: No.
- COVID-19 contact tracing / status: No.
- Data safety and privacy policy: both public URLs above.
