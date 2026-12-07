# Pitch In: design guide

Blue and white, clean and sporty. The source designs are in `design/screens/` (HTML mockups, 390×844 phone frames).

## Colours

| Token | Hex | Use |
|---|---|---|
| `brand` | `#1D4ED8` | Primary buttons, active tab, highlights, Team Blue |
| `brandDark` | `#0B3B8C` | Team Blue panel on the lineup card |
| `brandHover` | `#1E3A8A` | Pressed / link hover, text on light-blue tint |
| `ink` | `#0B1F4D` | Main text |
| `inkMuted` | `#4A5B82` | Secondary text, labels, inactive nav |
| `onBrandMuted` | `#DCE7FF` | Secondary text on blue backgrounds |
| `background` | `#F3F7FF` | Screen background (organizer app) |
| `surface` | `#FFFFFF` | Cards, inputs, nav bar, join page background |
| `tint` | `#E6EEFF` | Avatars, "Paid" chips, progress track, info banners |
| `border` | `#D6E2FB` | Card and divider borders |
| `inputBorder` | `#C9D8F8` | Text fields, unselected chips |
| `backupBorder` | `#A9C1F5` | Dashed border and number badges of the backup list |
| `divider` | `#EEF3FF` | Row separators inside lists |
| `warning` | `#C2410C` | Unpaid, late dropout, alert buttons |
| `warningBg` | `#FFF4EC` | Alert / unpaid chip background |
| `warningBorder` | `#F8D2B5` | Alert border |
| `warningText` | `#7C2D12` | Text inside alerts |
| `danger` | `#B91C1C` | Sign out |

Status pairs: **Paid** = `brand` on `tint`; **Unpaid** = `warning` on `warningBg`. Unpaid uses orange, not red, so it stands apart from blue by lightness as well as hue.

## Typography

- **Headings / numbers:** Space Grotesk, 600–700
  - Screen title 26, game title 20–24, big numbers 18–28, hero 44 (sign in)
- **Body:** Inter
  - Body 14–15, labels 13 (600), captions 12, section labels 13 uppercase with 0.8 letter-spacing

## Shape and spacing

- Screen side padding **20** (24 on sign-in / setup screens)
- Gaps between blocks **12–16**; inside cards **8–10**
- Radius: inputs & small buttons **12**, buttons **14–16**, cards **16**, hero card **20**, chips/pills **999**, bottom sheet **28** top corners
- Heights: inputs **48**, primary buttons **50–54**, chips **38–46**, nav bar **76**, list rows ~**56**
- Borders 1–1.5 px. A soft shadow only on the floating summary card (join page): `0 6 20 rgba(11,31,77,0.08)`

## Components

- **Primary button:** `brand` fill, white 15–16/600–700 text, radius 14–16
- **Secondary button:** white with 1.5 px `brand` (or `inputBorder`) border, `brand` text
- **Chip / position picker:** selected = `brand` fill, white text; unselected = white, `inputBorder` border
- **Card:** white, 1 px `border`, radius 16
- **Alert:** `warningBg`, `warningBorder` border, `warning` icon, `warningText` text
- **Avatar:** 34–36 circle, `tint` background, `brand` initial
- **Bottom nav:** 3 tabs (Games · Players · Group), active = `brand` 600, inactive = `inkMuted`
- **Icons:** 2 px stroke outline style (Lucide-like). In Flutter, use the `lucide_icons` package or Material Symbols Outlined.

## Screens → design files

| Screen | File | Who |
|---|---|---|
| Sign in | `SignIn.dc.html` | Organizer |
| First-time setup | `Onboard.dc.html` | Organizer |
| Home (Games tab) | `Main.dc.html` | Organizer |
| New game | `Create.dc.html` | Organizer |
| Game details (players, backups, payments) | `Game.dc.html` | Organizer |
| Balanced teams | `Teams.dc.html` | Organizer |
| Players tab | `Players.dc.html` | Organizer |
| Group tab | `Group.dc.html` | Organizer |
| Join link (web) | `Join.dc.html` | Player |
| Lineup card (shared image) | `Lineup.dc.html` | Shared to WhatsApp, 540×675 |

Names, amounts and the group name in the mockups are **sample data**. `[Turf name]` is a placeholder.
The live, clickable canvas: https://claude.ai/artifact/NL5qioPa2AHQZFPb6t4Nes
