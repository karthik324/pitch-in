# Pitch In: Project Plan

*Pickup football organizer · Owner: Karthik · Started: Nov 2026*

## 1. Why this project

- **Personal goal:** fix the organizing problems in my own weekly football group.
- **Learning goal:** learn **Supabase** (new to me) on a real project.
- **Skills it shows:** Flutter (mobile + web), Supabase backend, algorithms (team balancing), a statistical rating model (Elo), and product thinking.

## 2. The problem (how it works today)

1. One person books the turf on **Playo** and pays upfront.
2. People join through WhatsApp.
3. After the game, someone asks in WhatsApp for everyone to pay their share.
4. **Some people don't pay**, and the person who booked has to chase them or loses the money.
5. **Teams are picked randomly**, even though everyone knows who is good and which position each person plays. Games end up one-sided.

**Not a problem:** booking. Playo already handles it, so Pitch In does **not** compete with Playo. It covers everything *after* booking.

## 3. Who uses it

| User | Role | Needs to install / log in? |
|---|---|---|
| **Organizer** (the person who books) | Creates the game, tracks payments, makes teams, rates players | Installs the app, logs in |
| **Players** | Join, choose a position, mark themselves as paid | **No install, no login**: a web link opened from WhatsApp; they enter name + phone number once, and the device remembers it |

> **Key design decision:** players never have to install anything or create an account. One link shared in the WhatsApp group handles joining and payment status. Players enter their **name and phone number** the first time. The phone number identifies them across devices, and the device remembers it for next time.

## 4. First version (MVP) features

### 4.1 Create a game
- Organizer enters: turf name, date/time, total booking cost, **number of slots (even number)**.
- **Share per person = total cost ÷ slots, rounded up to whole rupees** (₹2,800 ÷ 12 = ₹234). It's fixed when the game is created and doesn't change if someone backs out (see 4.3).
- Formats: 5v5, 6v6, 7v7, 8v8, 9v9, 10v10, 11v11 (10–22 slots).

### 4.2 Join link (Flutter web)
- Organizer shares one link in WhatsApp.
- Player taps it and, the first time only, enters their **name and phone number** (remembered on the device after that).
- If they open the link on a new phone or browser, entering the same phone number links them to their existing profile, with no duplicates.
- They pick a position: **GK / DEF / MID / FWD**, and tap **"I'm in"**.
- Phone numbers are visible **only to the organizer**, never to other players.
- The list of who's in updates live.
- **Once all slots are full**, new joiners go on the **Backup** list.

### 4.3 Backups and dropouts
- **Confirmed players** fill the slots. **Backups** wait in line and aren't put into teams.
- **Swapping in a backup when a confirmed player backs out:**
  - **Only one backup:** they're swapped in **automatically**.
  - **Several backups:** the **first backup in line is pre-selected**, but the **organizer chooses** who actually gets the slot.
- **Notifying the backup:** when a backup is swapped in, the organizer gets an in-app alert with two options:
  - **"Notify backup"** opens WhatsApp with the backup's chat and a message already written (e.g. *"You're in for Sunday 7am at <turf>! Share is ₹X."*). The organizer just taps send.
  - **"Copy for group"** copies an announcement for the group chat (see 4.6).
- **No WhatsApp Business API.** It can't post to an existing friends' group (see section 8), so every message goes through the organizer, with one tap to copy or share. It costs nothing.
- **Who pays when someone backs out:**
  - **A backup (or someone the organizer finds) takes the slot:** the replacement pays the share. The player who dropped out owes nothing.
  - **Nobody takes the slot:** the **player who dropped out pays the share**, whenever they dropped out.
- **Match-day cut-off = 12 hours before kickoff** by default; each group can change it (Off, 2, 6, 12, 24 or 48 h) in Group → Group rules. Dropping out after this is marked a **late dropout** and the organizer gets an urgent alert, since there's little time left to find a replacement.
- If the count is odd or there are empty slots near game time, the app warns the organizer, who is responsible for finding players to make it even.

### 4.4 Payment tracking (no in-app payments for now)
- **Paid / unpaid list** for each game.
- The player taps **"I've paid"** on the web page, then the organizer confirms.
- The organizer can also mark someone as paid directly (e.g. paid in cash).
- **"Remind" button** writes a polite WhatsApp message tagging the people who haven't paid.
- Players pay the organizer however they already do (UPI app, cash). Pitch In only tracks who has paid.

### 4.5 Balanced teams
- The organizer **privately** rates each player's skill. **Only the organizer can see ratings**, never the players.
- The algorithm splits the **confirmed** players (not backups) into two teams, balancing:
  - total skill, and
  - positions (e.g. one GK per team, even split of DEF/MID/FWD).
- With 10–22 players (5v5 to 11v11), it tries **every possible split** (14 players ≈ 1.7k distinct splits; 22 players ≈ 350k, still well under a second on a phone) and picks the best one.
- **Variety:** pick randomly from the top few splits so the teams aren't identical every week.
- The organizer can still swap players by hand before finalizing.
- If a backup is swapped in after teams are made, the backup takes the empty spot, or the organizer can rebalance.

### 4.6 Group messages (copy & post)
The app writes ready-to-post messages. The organizer taps **Copy** (or **Share → WhatsApp**) and posts them in the group:
- **Game announcement:** time, turf, share per person, join link
- **Slot opened / backup in:** *"Rahul dropped out, Arjun is in from the backups"*
- **Payment reminder:** lists everyone who hasn't paid, with the amount
- **Teams:** text version of the lineup (alongside the image card)

Note: names pasted as `@Name` text don't become real WhatsApp mentions. Real tags have to be added by hand in WhatsApp. Listing the names is enough for a friends' group.

### 4.7 Shareable lineup card
- Generates an image of the two teams (names + positions only, **no ratings**) to post in WhatsApp.
- It's fun, and every share advertises Pitch In.

## 5. Team balancing logic (draft)

```dart
class Player {
  final String name; final double skill; final String pos; // GK, DEF, MID, FWD
  Player(this.name, this.skill, this.pos);
}

(List<Player>, List<Player>) balanceTeams(List<Player> p) {
  final n = p.length, half = n ~/ 2;
  var best = double.infinity;
  List<Player> bestA = [], bestB = [];
  for (var mask = 0; mask < (1 << n); mask++) {
    // Team A must include player 0, so mirrored splits aren't checked twice
    if (mask & 1 == 0 || _bits(mask) != half) continue;
    final a = [for (var i = 0; i < n; i++) if (mask & (1 << i) != 0) p[i]];
    final b = [for (var i = 0; i < n; i++) if (mask & (1 << i) == 0) p[i]];
    final score = (_sum(a) - _sum(b)).abs() + 2 * _posGap(a, b);
    if (score < best) { best = score; bestA = a; bestB = b; }
  }
  return (bestA, bestB);
}

int _bits(int x) { var c = 0; while (x > 0) { c += x & 1; x >>= 1; } return c; }
double _sum(List<Player> t) => t.fold(0, (s, p) => s + p.skill);
int _posGap(List<Player> a, List<Player> b) => ['GK', 'DEF', 'MID', 'FWD']
    .map((pos) => (a.where((p) => p.pos == pos).length -
                   b.where((p) => p.pos == pos).length).abs())
    .fold(0, (s, g) => s + g);
```

**Built** in `packages/team_balancer` (`topSplits`, `balance`):
- Enumerates splits with player 0 fixed on one side (no mirror duplicates); odd counts try both team sizes, so one team gets the extra player.
- Score = skill gap + 2 × position gap. Players with no position don't count towards positions. Unrated players count as 5.
- Variety: a random pick from the top 5 splits within 1 point of the best; "Reshuffle" avoids the current split.
- The app runs it in a background isolate; 22 players take well under a second.
- Saved teams are kept up to date when players change: a backup who swaps in takes the dropout's spot, newcomers join the smaller team, and the organizer can rebalance.

> **Decision: no LLM for this.** Team balancing is an optimization problem with an exact answer. A simple algorithm is faster, always correct, and runs offline. The "smart" part is the rating system below.

## 6. Version 2: automatic skill ratings (Elo)

**Problem it solves:** manual ratings are subjective and take effort to keep up to date.

**How it works:**
1. After each game, the organizer enters the score (or just who won or drew).
2. Team rating = average of its players' ratings.
3. Expected result for Team A: `E = 1 / (1 + 10^((Rb − Ra) / 400))`
4. Actual result `S`: win = 1, draw = 0.5, loss = 0.
5. Each player on Team A: `rating += K × (S − E)` (Team B gets the opposite change).
6. Optional: a bigger K when the goal margin is big.

**Starting ratings:** begin with the organizer's private ratings converted to Elo (e.g. 1–10 → 800–1200), then let game results adjust them.

**Visibility:** Elo ratings are **organizer-only**, just like the manual ratings.

**Built** in `packages/team_balancer` (`replayElo`) and the app:
- The organizer enters the score from game details once the game has kicked off (Enter / Edit / Remove result). Saving marks the game `played`.
- 1–10 maps linearly onto 800–1200; unrated players start at 5. K = 32, with the World Football Elo margin rule (2 goals ×1.5, 3 goals ×1.75, +⅛ per extra goal).
- Ratings aren't stored: they're replayed from every game with saved teams and a score, oldest first, starting from the current manual ratings. Correcting or removing an old score just works; changing a manual rating shifts that player's history by the same amount. `player_ratings.elo_rating` stays unused.
- A game with a score but no saved teams is recorded but changes no ratings.
- Teams use a player's results-based rating once they have 3 rated games (only games before this one count), otherwise the manual rating.
- The Players sheet shows it: "From results: 7.6 · ▲0.4 last game", with the game count.

**Later upgrade:** TrueSkill, which also tracks how *certain* each rating is and handles new players better.

## 7. Later features (after the MVP)

- **UPI pay button** (deep link with amount + organizer's UPI ID filled in)
- Player stats: games played, win rate, attendance streak. **Built** (organizer only, in the player sheet): played, W · D · L and win rate from scored games with saved teams (win rate after 3), and "in a row": the group's most recent past games played without missing one
- MVP vote after each game (through the same web link)
- Running balance of who owes money across games
- Recurring games (e.g. "every Sunday 7am" auto-creates the next game)
- Several groups per organizer
- **Co-organizers:** invite a friend as admin of the group (the `group_admins` table is ready for it)
- **Sign in with Apple** when the iOS app is built
- Phone OTP login, only if organizers ask for it
- Optional player accounts (for stats across devices)
- Verified payments through a payment gateway (only if it's ever needed)

## 8. Tech stack

| Part | Choice |
|---|---|
| Organizer app | Flutter (Android first, iOS later) |
| Player join page | Flutter web (same codebase, shared logic) |
| Backend | **Supabase**: Postgres database, Auth (organizer only), Realtime (live join list) |
| Organizer login | **Google Sign-In** → Supabase Auth (`google_sign_in` package + `signInWithIdToken`); see section 8.1 |
| Player identity | No login: name + **phone number** entered once, saved in browser storage; the phone number matches the same player across devices (no OTP for now) |
| Notifying backups | `wa.me/<number>?text=<message>` link opens WhatsApp with the message already written; the organizer taps send |
| Group messages | Copy to clipboard / share sheet; the organizer posts them in the WhatsApp group |
| WhatsApp Business API | **Not used.** Its Groups API only works for official business accounts, in groups the business creates itself (max 8 people), so it can't post to an existing friends' group. Free alternatives above. |
| Privacy of ratings & phone numbers | Supabase **Row Level Security**: ratings and phone numbers readable only by the group's admins (`auth.uid()` must be in `group_admins`) |
| State management | BLoC |
| Team balancing / Elo | Pure Dart package inside the repo, unit-tested |
| Lineup card image | Render a widget to an image, then share it |
| CI | GitHub Actions: tests + builds |

**Supabase things to learn along the way:** table design in Postgres, Row Level Security policies, Realtime subscriptions, the `supabase_flutter` package, and possibly Edge Functions (e.g. for the reminder message or auto-filling from backups).

### 8.1 Organizer authentication

**Method: Google Sign-In through Supabase Auth.**

- **Why Google:**
  - One tap on Android: almost every phone is already signed in to Google.
  - No passwords to forget and no reset flows to build.
  - Free.
  - Supabase handles sessions, so the organizer stays logged in.
- **Not chosen for now:**
  - *Phone OTP:* every SMS costs money, and sending SMS in India needs **DLT registration** with TRAI (sender ID + message templates). Reconsider later if organizers ask for it.
  - *Email magic link:* free, but switching to an email app is clunky on a phone.
  - *Email + password:* forgotten passwords and reset flows.

**Flow:**
1. **Sign-in screen** → "Continue with Google" (use Google's official sign-in button from the package).
2. **First time only, a one-step setup:**
   - name (pre-filled from Google), phone number, group name
   - creates the organizer's **player profile**, linked by phone number (the organizer plays too, so they appear in teams, payments and stats), and the **group**, with them as admin
   - the group's usual turf, time and cost can be set later in the Group tab
3. After that the app opens straight to Games.

**Privacy (RLS):** every policy on ratings and phone numbers checks that `auth.uid()` is an admin of that group.

**Built for co-organizers from day one:** admins are stored in a `group_admins` table instead of one `organizer_id` column. The first version has one admin per group, but adding a co-organizer later needs no schema change.

**iOS later:** an iOS app that offers Google login also needs a privacy-focused option, which in practice means **Sign in with Apple**. Supabase supports it, so add it when building for iOS.

**Players:** unchanged. No login, just name + phone number on the web link.

## 9. Data model (draft)

- **groups**: id, name, created_by (user id), default_turf, default_kickoff, default_format, default_cost, late_dropout_hours *(default 12; 0 = off)*
- **group_admins**: group_id, user_id (Supabase auth user), role (`owner` | `co_organizer`)
- **players**: id, group_id, name, phone *(admins only via RLS; unique per group)*, preferred_position, user_id *(set only for organizers; links their login to their player profile)*, removed_at *(set when the organizer removes them; history kept)*
- **player_ratings** *(admins only via RLS)*: player_id, manual_skill, elo_rating
- **games**: id, group_id, turf, date_time, total_cost, slots, share_per_person, status (open / full / teams_made / played / settled)
- **participations**: game_id, player_id, position, joined_at,
  - role: `confirmed` | `backup`
  - backup_order (1, 2, 3… position in the backup line)
  - state: `active` | `dropped` | `replaced`
  - dropped_at (timestamp, used to check whether they dropped out on match day)
  - payment_status: `unpaid` | `claimed` | `confirmed` | `not_owed`
  - replaced_by (player_id of the backup who took the slot, if any)
- **teams**: game_id, team_a [player_ids], team_b [player_ids]
- **results**: game_id, score_a, score_b

**Payment rule:**
- Confirmed and active → owes the share.
- Dropped and replaced → `not_owed` (the replacement now owes it).
- Dropped, not replaced → **still owes** the share (any time).
- Backup never swapped in → `not_owed`.
- Dropped within the group's late-dropout window (12 hours by default) → also flagged `late_dropout` (for alerts and, later, stats).

## 10. Milestones

| When | Goal |
|---|---|
| **Week 0** | **Validate:** show this plan to the group and the usual organizer. Would they use a link next game? Set up the Supabase project + learn the basics. |
| Weeks 1–2 | MVP: Google sign-in + first-time setup, create game, join link, backups, payment tracking, reminder message |
| Week 3 | Team balancer + lineup card. **Use it for a real game.** |
| Week 4 | Fix what the group complains about. Add result entry. |
| Weeks 5–6 | Elo ratings, player stats |
| Week 7+ | Polish, Play Store release, invite other groups at the turf |
| Ongoing | Track usage numbers for the resume; write blog posts on the team-balancing algorithm and on learning Supabase |

## 11. What success looks like

- My own group uses Pitch In every week without me pushing it.
- At least 3–5 other groups using it.
- Fewer unpaid shares, and fewer complaints about lopsided teams.
- Resume line with real numbers, e.g. *"Built and launched Pitch In; used by N groups, M games organized"*.

## 12. Decisions made

- [x] Backend: **Supabase** (also a learning goal)
- [x] Name: **Pitch In**
- [x] Players: **no login** for now; **name + phone number** entered once, remembered on the device; the phone number links the same player across devices
- [x] Payments: **no UPI / in-app payments** for now; tracking only
- [x] Ratings: **organizer-only**
- [x] Player count: even number of slots; extra people go on a **Backup** list and are swapped in if someone backs out; the organizer finds players if there are too few
- [x] Share per person: **fixed**. A dropout pays unless someone takes their slot
- [x] Match-day cut-off: **12 hours before kickoff** by default, **changeable per group** (Group → Group rules; Off turns it off). Each dropout is flagged when it happens, so a change doesn't relabel past ones. In this version it **only flags late dropouts**; it doesn't block dropping out or change payments
- [x] Phone numbers: **trusted**, no OTP verification for now
- [x] WhatsApp: **no Business API**; the app writes messages and the organizer copies or shares them into the group
- [x] Backup swap: **automatic** when there's one backup; with several, the first in line is pre-selected and the **organizer chooses**
- [x] Join page hosting: **Firebase Hosting** (separate web entry point `lib/main_join.dart`); `<project>.web.app` until the domain is registered
- [x] Backups are **notified** through a WhatsApp message the app writes for the organizer to send
- [x] Name availability: **"Pitch In" is free** on the Play Store, on pub.dev, and as a domain
- [x] Organizer login: **Google Sign-In** via Supabase Auth; a one-step setup links the organizer to their player profile and creates the group
- [x] Admins stored in a **`group_admins` table** so co-organizers can be added later without a schema change
- [x] Settings tab replaced by a **Group** tab (defaults, rules, profile, sign out)
- [x] **Editing players:** the organizer can change any player's name and phone (and their own) from the player sheet or Group → You
- [x] **Removing players:** anyone who has been in a game is only **hidden** (`removed_at`): past games, payments, teams and stats are kept, and joining again from a link (or adding the same phone by hand) brings them back. Players with no games can be **deleted** for good. The delete policy refuses anyone else, and the organizer's own profile

## 13. Open questions

- [ ] Register the domain (Karthik).
- [x] **Terms** and **Privacy Policy** written (`web/terms.html`, `web/privacy.html`), served with the join page at `/terms` and `/privacy`, and linked from sign-in, the Group tab and the join page. Contact: pitchin.dev@gmail.com.
- [x] **Account deletion:** Group tab → Delete account (`delete_my_account()`; type DELETE to confirm). Deletes the login and every group where they're the only organizer. Web route for the Play form: `/privacy#delete`; players request deletion by email.
