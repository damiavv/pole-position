# Pole Position — Design

This document defines the visual design of the Pole Position Flutter app. It is based on the prototype screens in `design/1.png`–`design/8.png`. The prototype is the **visual direction, not a strict copy**: it is incomplete and uses placeholder data, so this document keeps its look and feel but fixes layout, readability and data problems.

Prototype screens:

| File | Screen |
|---|---|
| `1.png` | Home |
| `2.png` | Analytics hub (Driver Statistics expanded) |
| `3.png` | Driver Statistics (driver details) |
| `4.png` | Team Statistics (team details) |
| `5.png` | Race Results |
| `6.png` | Prediction hub (Race Outcome expanded) |
| `7.png` | Podium Finish |
| `8.png` | Probability Visualization |

Measurements below are converted from the 1080 px wide prototype to Flutter logical pixels (dp), assuming a 360 dp wide phone (1 dp ≈ 3 px), then rounded to a 4 dp grid.

---

## 1. Theme

### 1.1 Look and feel

- A dark **maroon** background with **light blush-pink** rounded cards on top of it.
- Bold, **uppercase, widely letter-spaced** titles in pale pink or white.
- **Coral** as the single accent colour (active navigation, podium blocks, chart highlights).
- Big, friendly, rounded shapes (accordions, cards) and simple filled icons.

### 1.2 Colour palette

Hex codes were sampled from the prototype images. "Proposed" marks a change for readability or consistency.

| Token | Hex | Use | Source |
|---|---|---|---|
| `maroon` | `#552828` | App background; text on pink cards | prototype |
| `maroonDeep` | `#451F1F` | Bottom navigation bar background, pressed states on maroon | proposed (slightly darker than background, to separate the nav bar) |
| `blush` | `#FFD4D4` | Cards, accordions, race cards, segmented control; page titles on maroon | prototype |
| `blushSelected` | `#D5B8B8` | Selected segment, pressed card | prototype |
| `pink` | `#FFBDBD` | "POSITION" in the logo, inactive nav icons | prototype |
| `coral` | `#FF6262` | Accent: active nav icon, podium blocks, highlighted bars, buttons | prototype |
| `logoRed` | `#FF0000` | "POLE" in the logo **only** | prototype |
| `headerRed` | `#C8102E` | Column headers inside pink tables (bold, large only) | prototype |
| `white` | `#FFFFFF` | Section headings and driver/team names on maroon | prototype |
| `mutedOnCard` | `#6B5050` | Secondary text on pink cards (list items, dates, circuit names) | **proposed**: the prototype's `#806A6A` is only 3.7:1 on `#FFD4D4`; `#6B5050` is 5.4:1 |
| `divider` | `#E5BFBF` | Dividers between list rows inside cards | prototype (`#E2BCBC`–`#EAC6C6`) |
| `selectedBorder` | `#B09494` | Border of the selected race card | prototype |
| `chartSurface` | `#FFF0F0` | Background of chart cards | **proposed**: replaces the prototype's grey `#E6E7E7`, which does not match the palette |
| `chartLine` | `#E12B91` | Single-series line charts (points + line) | prototype |
| `chartBar` | `#552828` | Single-series bar charts | **proposed**: replaces the prototype's black bars |

**Contrast checks (WCAG ratio):**

| Text / background | Ratio | Rule |
|---|---|---|
| `blush` on `maroon` | 9.1 | OK for all text |
| `white` on `maroon` | 12.2 | OK for all text |
| `maroon` on `blush` | 9.1 | OK for all text |
| `mutedOnCard` on `blush` | 5.4 | OK for all text |
| `coral` on `maroon` | 4.2 | Icons and large/bold text only |
| `maroon` on `coral` | 4.2 | Large/bold text only (podium blocks) |
| `white` on `coral` | 2.9 | **Avoid**: the prototype uses this on the podium blocks; use `maroon` instead |
| `headerRed` on `blush` | 4.4 | Large/bold text only |
| `logoRed` on `maroon` | 3.1 | Logo only (very large) |

**Team colours (for multi-series charts).** These are approximations of team colours, darkened where needed so lines stay visible on the light `chartSurface`. Team names match the dataset exactly.

| Team (dataset name) | Seasons | Hex |
|---|---|---|
| Red Bull Racing | 2021–2025 | `#3671C6` |
| Ferrari | 2021–2025 | `#E8002D` |
| Mercedes | 2021–2025 | `#00A19C` |
| McLaren | 2021–2025 | `#FF8000` |
| Aston Martin | 2021–2025 | `#229971` |
| Alpine | 2021–2025 | `#0093CC` |
| Williams | 2021–2025 | `#1868DB` |
| Haas F1 Team | 2021–2025 | `#7D8285` |
| AlphaTauri / RB / Racing Bulls | 2021–23 / 2024 / 2025 | `#2B4562` / `#6692FF` / `#6692FF` |
| Alfa Romeo Racing / Alfa Romeo / Kick Sauber / Audi | 2021 / 2022–23 / 2024–25 / 2026 | `#B12039` / `#B12039` / `#01A10E` / `#9B1B30` |
| Cadillac F1 Team | 2026 | `#3C3C3C` |

Charts never rely on colour alone: lines also get a direct text label at the end (as in `4.png`), and teammates use a solid vs dashed line.

### 1.3 Fonts

The prototype uses **Poppins** throughout (except the results table in `5.png`, which is a pasted Arial table; that is replaced). Load it with the `google_fonts` package.

| Style | Size / weight | Letter spacing | Case | Colour | Example |
|---|---|---|---|---|---|
| Logo | 30 sp, Bold 700 | 3 | Upper | `logoRed` + `pink` | POLEPOSITION |
| Page title | 28 sp, Bold 700 | 4 | Upper | `blush` | ANALYTICS |
| Section heading | 18 sp, Bold 700 | 3 | Upper | `white` | RACE, QUICK ACCESS |
| Accordion title | 16 sp, Bold 700 | 0.5 | Upper | `maroon` | DRIVER STATISTICS |
| List item | 15 sp, SemiBold 600 | 0.3 | Upper | `mutedOnCard` | MAX VERSTAPPEN |
| Card title | 14 sp, Bold 700 | 0.3 | Upper | `maroon` | JAPANESE GP |
| Body | 14 sp, Regular 400 | 0 | Sentence | `white` / `maroon` | Chart subtitles |
| Caption | 12 sp, Light 300 | 0 | Sentence | `mutedOnCard` | Round 3 · 2025 |
| Big number | 40 sp, Bold 700 | 0 | — | `maroon` | P1, 41.9% |

Long uppercase titles with wide spacing wrap badly (see "PROBABILITY VISUALIZATION" in `8.png`). Page titles use `maxLines: 2` and shrink to 24 sp when the text is longer than about 14 characters.

### 1.4 Cards, corners and borders

| Element | Corner radius | Padding | Notes |
|---|---|---|---|
| Accordion section (closed and open) | 20 dp | 16 dp horizontal, 14 dp vertical | `blush`, no shadow; min height 52 dp |
| Race card | 12 dp | 12 dp | `blush`, width 168 dp; selected = 2 dp `selectedBorder` border |
| Chart card | 12 dp | 16 dp | `chartSurface` |
| Table card | 20 dp | 12 dp | `blush` (replaces the white table in `5.png`) |
| Segmented control | full pill (999) | 4 dp | `blush` track, `blushSelected` thumb |
| Podium block | 12 dp (top corners) | 12 dp | `coral` with `maroon` text |
| Avatar | circle | — | 40 dp in lists, 64 dp in headers |

No drop shadows: the prototype is flat, and colour contrast separates cards from the background.

### 1.5 Spacing

4 dp grid.

| Token | Value | Use |
|---|---|---|
| `xs` | 4 dp | Icon-to-text gap inside chips |
| `sm` | 8 dp | Between race cards in the carousel |
| `md` | 12 dp | Between accordion sections; between list rows |
| `lg` | 16 dp | Card padding |
| `xl` | 20 dp | Screen side margin |
| `xxl` | 28 dp | Between a section heading and the previous block |

### 1.6 Icons

Material **rounded** icons (`Icons.*_rounded`), filled, matching the prototype's simple filled shapes.

| Use | Icon |
|---|---|
| Home tab | `Icons.home_rounded` |
| Analytics tab | `Icons.bar_chart_rounded` |
| Predictions tab | `Icons.sports_score_rounded` (checkered flag) |
| Profile tab | `Icons.person_rounded` |
| Search | `Icons.search_rounded` |
| Accordion open/close | `Icons.expand_more_rounded` (rotates 180° when open) |
| Navigate into a row | `Icons.chevron_right_rounded` |
| Info / disclaimer | `Icons.info_outline_rounded` |

**Country flags** on race cards: the dataset has no country column, so the app keeps a small map from event name to country code (e.g. `Japanese Grand Prix` → `JP`) and draws round flag images from a flag package or local assets.

**Driver photos and team logos:** the prototype uses official photos and logos, which are copyrighted or trademarked. The app uses an **initials avatar** instead (driver code, e.g. "VER", on a circle in the team colour). Real photos can be added later only if their licence allows it.

### 1.7 Bottom navigation

Four tabs in the prototype: **Home, Analytics, Predictions, Profile**. A fifth tab, **Fantasy** (star icon), was added for Feature 2 (2026-12-08), between Predictions and Profile.

- Background `maroonDeep`, height 72 dp.
- Icons 28 dp (the prototype's icons are about 43 dp, which takes too much space).
- Active: `coral` icon + label. Inactive: `pink` icon + label.
- **Labels added** (12 sp, SemiBold) under each icon. The prototype has none, which makes the tabs harder to understand and to read with a screen reader.
- Each tab keeps its own navigation stack, so switching tabs does not lose your place.

---

## 2. Screens

### 2.1 Global patterns

- **Season selector**: the dataset covers 2021–2025, while the prototype shows 2026 dates. Screens that depend on a season show a small `blush` pill (e.g. "2025 ▾") next to the page title. It defaults to the latest season (`GET /seasons`).
- **Race carousel**: a horizontal list of race cards for the selected season (`GET /seasons/{season}/races`). The dataset has **no race dates or circuit names**, so cards show the flag, the short event name (e.g. "JAPANESE GP") and "Round 3 · 2025". Dates and circuits can be added later if the backend gets them (FastF1's event schedule has both). The carousel scrolls to the selected race.
- **Accordion hubs**: Analytics and Predictions are menus of accordion sections (the prototype's main pattern). Opening a section shows a short list. Tapping a row opens the detail screen.
- **States**: every screen that loads data has a loading state (skeleton cards in `blushSelected`), an error state (message + "Try again" button) and an empty state (e.g. "No races in this season yet").
- **Prediction disclaimer**: every prediction screen shows "Predictions are estimates based on 2021–2025 results, not guarantees." in a small banner.

### 2.2 Screen list

"Endpoint" lists the backend endpoints a screen uses. All of them exist (backend Steps 1–14).

#### Home tab

**1. Home** (prototype `1.png`, improved)
- Logo "POLEPOSITION" + search icon.
- RACE: race carousel for the latest season; selecting a card changes the blocks below.
- **Prediction preview** card (new): the top 3 drivers by winner chance for the selected race, with a "See full prediction" link. This puts the app's main feature on the first screen.
- **Results preview** card (new): podium of the selected race (positions 1–3) with a "Full results" link.
- QUICK ACCESS: the three prototype items (Driver statistics, Race results, Podium prediction) become **tappable shortcut rows** that go straight to the screen. In the prototype they are accordions on the home screen, which repeats the Analytics hub.
- Endpoints: `/seasons`, `/seasons/{season}/races`, `/predict/{season}/{round}`, `/results/{season}/{round}`.

**2. Search** (new; opened from the search icon)
- Search field on a `blush` pill; results grouped as Drivers, Teams, Races.
- Searches the lists already loaded for the selected season (driver standings, team standings, races). No new endpoint needed.

#### Analytics tab

**3. Analytics hub** (prototype `2.png`)
- Accordion sections: **Standings** (new), **Driver statistics**, **Team statistics**, **Race analysis**, **Compare drivers**.
- Driver statistics opens a list of drivers (initials avatar + name + team), sorted by championship position for the selected season. Team statistics opens the list of teams. Race analysis opens the race list.
- Endpoints: `/standings/drivers/{season}`, `/standings/teams/{season}`, `/seasons/{season}/races`.

**4. Standings** (new)
- Segmented control: **Drivers | Teams**.
- Table card: position, driver (avatar + name) or team, points, wins.
- A round slider ("After round 12 of 24") uses `?after_round=N` to show how the standings changed.
- A small note under the table: "Grand Prix points only. Sprint points are not included." (the backend returns this note).
- Endpoints: `/standings/drivers/{season}?after_round=N`, `/standings/teams/{season}?after_round=N`.

**5. Driver details** (prototype `3.png`, improved)
- Header: avatar (64 dp), name, team, season selector.
- **Stat tiles row** (new): points, wins, podiums, average finish, average grid.
- Charts:
  - **Finishing position by round** (line, y-axis reversed so P1 is at the top). Replaces the prototype's chart, which uses placeholder years 2015–2030.
  - **Points progression** (cumulative points line).
  - **Wins / podiums / poles per season** (bar chart across 2021–2025).
- The prototype's Practice / Qualifying / Race tabs become **Qualifying | Race**: the dataset has no practice data. Qualifying shows qualifying positions; Race shows finishing positions.
- Endpoint: `GET /drivers/{code}?season=YYYY` (summary per season including poles and championship position, plus round-by-round qualifying, grid, finish and cumulative points for the selected season).

**6. Team details** (prototype `4.png`, new screen in the same style)
- Header: team-colour circle with team initials (no logo), team name, season selector.
- Stat tiles: points, wins, podiums, constructor position.
- **Constructor standings by round** (multi-line chart of the top teams, with direct labels and flag markers on the x-axis, as in `4.png`).
- **Wins per season** (bar chart).
- **Drivers this season**: list of the team's drivers with their points; tapping one opens Driver details.
- Team names changed over time (AlphaTauri → RB → Racing Bulls; Alfa Romeo Racing → Alfa Romeo → Kick Sauber). The screen shows the name used in the selected season and notes earlier names.
- Endpoint: `GET /teams/{team}?season=YYYY` (summary per season with drivers, plus per-round points, cumulative points and constructor position after each round; `related_names` gives earlier/later team names). The multi-team chart calls it once per team shown.

**7. Race analysis** (new; includes the prototype's Race Results `5.png`)
- Race carousel at the top.
- Segmented control: **Results | Grid vs finish**.
- **Results**: table card with POS, DRIVER, TEAM, GRID, PTS. The prototype's RACE TIME, LAPS and PITS columns are dropped because the dataset does not have them. Drivers who did not start show "DNS".
- **Grid vs finish**: a row per driver showing grid → finish with an up/down arrow and the number of places gained or lost.
- Endpoint: `/results/{season}/{round}`.

**8. Compare drivers** (new screen in the same style)
- Two driver pickers (dropdown pills) and the season selector.
- Head-to-head card: "NOR 14 – 10 PIA, finished ahead in 24 races".
- Side-by-side stat tiles (points, wins, podiums, best finish, avg finish, avg grid).
- Cumulative points chart with both drivers.
- Endpoint: `/compare/drivers/{season}?drivers=NOR,PIA`.

#### Predictions tab

**9. Prediction hub** (prototype `6.png`, changed)
- Race carousel at the top, so the race is chosen once for all prediction screens.
- Accordion sections: **Qualifying** (Pole position, Top 10 in qualifying; added 2026-12-08), **Race outcome** (Race winner, Podium finish), **Probability visualization**, **Prediction insights**, **Prediction history**, **What-if tool**.
- **Two-stage prediction** (Feature 1, 2026-12-08): qualifying rows are labelled "Stage 1: predicted before qualifying", race rows "Stage 2: uses the qualifying result". The earlier removal of the prototype's qualifying rows is reversed now that the pole and top-10 models exist.
- Endpoint: `/seasons/{season}/races`.

**9a. Qualifying prediction** (Feature 1, new screen in the same style)
- Same layout as the race prediction screens (carousel, disclaimer, unseen-season / in-sample note) plus a "Stage 1 · before qualifying" note. Race prediction screens show a matching "Stage 2 · after qualifying" note.
- Segmented control **Pole | Top 10**. Pole: large card "Most likely pole" with the pole chance (adds up to 100%), ranked bars for the other drivers, note that pole is hard to predict. Top 10: drivers ordered by top-10 chance (0–100% scale), split into "Predicted top 10" and "Outside the predicted top 10".
- For past races each row shows "Qualified PN", plus a result line (who took pole and their rank; how many of the predicted top 10 qualified in the top 10).
- "How accurate is it?" card: 2025 test and unseen 2026 results vs the previous-race baseline, from `GET /model/info` → `qualifying`.
- Endpoint: `GET /predict/qualifying/{season}/{round}`.

**10. Race winner** (new screen in the same style)
- Large card for the top driver: avatar, name, team, winner chance as a big number.
- Below it, a ranked list of the next drivers with their winner chance.
- Endpoint: `/predict/{season}/{round}`.

**11. Podium finish** (prototype `7.png`, changed)
- Podium visual with three `coral` blocks of different heights and `maroon` text (white on coral fails contrast).
- The model does not predict exact finishing positions, so the blocks are labelled **"Most likely podium"** with each driver's **podium chance**, not "P1 / P2 / P3". The tallest block is the highest podium chance.
- Initials avatars instead of photos.
- Endpoint: `/predict/{season}/{round}` (`podium_chance`).

**12. Probability visualization** (prototype `8.png`, changed)
- Segmented control: **Winner | Podium**.
- Each driver row: rank, avatar, name, and a horizontal bar with the percentage. Winner chances add up to 100%; podium chances each go up to 100% (three podium places).
- The prototype's numbers (98.3%, 95.7%, …) are placeholders and too high; the real values are much more spread out (e.g. 49%, 36%, 9%).
- Endpoint: `/predict/{season}/{round}`.

**13. Prediction insights** (new screen in the same style)
- "Why this prediction?" card for the top 3 drivers: grid position, qualifying position, recent average finish, points before the race.
- "What the model looks at" card: feature importance from the ML report (qualifying position > grid position > recent average finish > previous finish).
- "How accurate is it?" card: 2025 test results vs the grid-position baseline (winner 13/24 vs 16/24; podium 52/72 vs 54/72), written in plain language.
- Disclaimer banner.
- Endpoints: each driver in `GET /predict/{season}/{round}` and `POST /predict/upcoming` has an `inputs` object (the pre-race values the model used; `null` = no history yet this season). `GET /model/info` gives model names, feature-importance order per model, 2025 test results vs the baseline, and the disclaimer.

**14. Prediction history** (new screen in the same style)
- One row per race that has a **saved pre-race prediction**: predicted winner and predicted podium vs the actual result, with ✓/✗ and podium hits (0–3), and a hit-rate summary at the top. Races without a result yet show "Awaiting result".
- Predictions are saved when they are made (before the race) and never recalculated with a newer model, so 2021–2025 races have no history. Empty state: "No saved predictions for this season yet. Predictions made before a race will appear here."
- Endpoint: `GET /predictions/history/{season}`.

**15. Upcoming race** (new) → built as the **What-if grid**
- There is no source of real upcoming qualifying results yet, so this is a clearly labelled what-if tool: an imaginary extra race after the last race in the data, with the same line-up. Nothing is saved (`save=false`).
- **Stage 1 · before qualifying**: "Predict qualifying" sends the line-up only to `POST /predict/qualifying/upcoming` and shows the most likely pole sitter and the predicted top 10. "Use predicted order as qualifying order" copies the predicted order (by pole chance) into stage 2.
- **Stage 2 · after qualifying**: the user drags drivers (or uses the arrows) to set the qualifying order and taps Predict (`POST /predict/upcoming`) to see winner chances and the most likely podium.

#### Fantasy tab (Feature 2, added 2026-12-08)

Name: always **"Fantasy Mode"** (never the official game's name). Single player: no leagues, friends, chat or leaderboards; the user plays against the **suggested team**. Login: Firebase Auth (email + password) only; all data is in the backend database.

**18. Fantasy hub**
- Signed out: intro card (what Fantasy Mode is, beginner help), **Sign in** / **Create account** buttons, "How it works" row. If Firebase is not set up: a banner says login is not set up, and the rest of the app works as before.
- Signed in: "Signed in as …" + Sign out, **Season total** card (points, races scored, suggested teams' total and the difference), "How it works", then one card per race (latest first): event, "Round N · Replay/Live", status on the right ("Pick team", "Team saved", "Locked", "Missed", or "N pts" + "suggested N pts").
- Endpoints: `GET /fantasy/rules` (seasons), `GET /fantasy/{season}`.

**19. Fantasy race (pick team / result)**
- Header: event, round, mode banner. **Replay** = race already happened: the result stays hidden until saving, and saving locks the team (a confirm dialog explains this). **Live** = picks can change until the race start time (shown in local time). Note on the prediction stage (after qualifying = uses the grid; before qualifying = qualifying model, no places gained).
- Budget card: "$X of $100M", progress bar (red when over budget), "Drivers n/5 · Constructor n/1 · Predicted N pts", **Suggested team** button (fills the best predicted team within budget) and Clear; the suggested team is also written out.
- **Drivers** list (predicted order) then **Constructor** list. Each row: avatar/badge, name, team, **one-line reason** (e.g. "Qualified P2, good recent form, won the last race."), price and predicted points, check icon; selected rows use `blushSelected`. A 6th driver shows a SnackBar.
- Sticky bottom bar: hint ("Pick 2 more drivers and a constructor", "Over budget by $3M") and Save button ("Save and lock team" for replay).
- Locked: **Your points** card (total, drivers + constructor, predicted, comparison with the suggested team), team rows with "P5 → P2 · 18 for the finish + 3 gained", constructor = both drivers, suggested team card (predicted vs real points). Locked without result: "Points appear after the race result is added".
- Endpoints: `GET /fantasy/{season}/{round}`, `PUT /fantasy/{season}/{round}/team`.

**20. How it works** (scoring guide): cards for team/budget, prices, scoring (with the P1–P10 points chips and a worked example), locking, predicted points and the suggested team; banner "not the official F1 game, no money or prizes". Endpoint: `GET /fantasy/rules`.

**21. Sign in / Create account**: email + password fields, error text in plain words, "Forgot password?" (reset email), switch between sign in and create account. Light-coloured text buttons (they sit on the maroon background).

Profile (screen 16) has an **Account (Fantasy Mode)** card at the top: email or "Not signed in" with Sign in / Sign out.

#### Profile tab

**16. Profile** (new; no login yet)
- **Favourites**: favourite driver and team, stored on the phone. Used to highlight that driver in lists and charts.
- **Default season**.
- **About the predictions**: link to the insights text and the disclaimer.
- **Data and credits**: "Data from FastF1" and the dataset years.
- **App version**.
- Later: "Sign in" (Firebase Auth) appears at the top when the fantasy mode is built.

**17. About / methodology** (new)
- A short, plain-language explanation of the data, the two models, and their accuracy and limits, matching the FYP report.

**Later (not designed in detail yet):** Sign in (Firebase Auth, login only) and **Fantasy Mode** (Feature 2 in the CLAUDE.md roadmap: 5 drivers + 1 constructor within a budget, predicted fantasy points with plain-words reasons, suggested team). These would add a "Fantasy" section in Profile or a fifth tab.

---

## 3. Flutter theme plan

### 3.1 Packages

| Package | Use |
|---|---|
| `google_fonts` | Poppins |
| `fl_chart` | Line and bar charts |
| `http` | Calls to the FastAPI backend |
| `shared_preferences` | Favourites and default season (Profile) |
| A flag package or local flag assets | Round country flags on race cards |

### 3.2 Folder structure

```
flutter_app/lib/
├── main.dart
├── theme/
│   ├── app_colors.dart        # colour tokens from section 1.2 + team colours
│   ├── app_spacing.dart       # spacing and radius tokens
│   └── app_theme.dart         # ThemeData
├── services/api_client.dart   # one method per backend endpoint
├── models/                    # Race, RaceResult, StandingRow, Prediction, ...
├── widgets/                   # reusable widgets (section 3.4)
└── screens/                   # one folder per tab: home/, analytics/, predictions/, profile/
```

### 3.3 ThemeData

The app has a dark background with light cards, which doesn't fit Material's default light or dark scheme. The `ColorScheme` is set by hand, and colours that Material has no slot for go into a `ThemeExtension`.

```dart
// theme/app_colors.dart
class AppColors {
  static const maroon        = Color(0xFF552828);
  static const maroonDeep    = Color(0xFF451F1F);
  static const blush         = Color(0xFFFFD4D4);
  static const blushSelected = Color(0xFFD5B8B8);
  static const pink          = Color(0xFFFFBDBD);
  static const coral         = Color(0xFFFF6262);
  static const logoRed       = Color(0xFFFF0000);
  static const headerRed     = Color(0xFFC8102E);
  static const mutedOnCard   = Color(0xFF6B5050);
  static const divider       = Color(0xFFE5BFBF);
  static const selectedBorder= Color(0xFFB09494);
  static const chartSurface  = Color(0xFFFFF0F0);
  static const chartLine     = Color(0xFFE12B91);
  static const chartBar      = Color(0xFF552828);

  static const teams = <String, Color>{
    'Red Bull Racing': Color(0xFF3671C6),
    'Ferrari': Color(0xFFE8002D),
    // ... all names from section 1.2
  };
}
```

```dart
// theme/app_theme.dart
ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
  final text = GoogleFonts.poppinsTextTheme(base.textTheme);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.maroon,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.coral,          // accent
      onPrimary: AppColors.maroon,
      secondary: AppColors.blush,
      onSecondary: AppColors.maroon,
      surface: AppColors.maroon,         // page background
      onSurface: AppColors.blush,
      surfaceContainer: AppColors.blush, // cards
      error: AppColors.headerRed,
    ),
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(   // page title
          fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: 4, color: AppColors.blush),
      titleLarge: text.titleLarge?.copyWith(           // section heading
          fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3, color: Colors.white),
      titleMedium: text.titleMedium?.copyWith(         // accordion / card title
          fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.maroon),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14),
      labelSmall: text.labelSmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w300),
    ),
    cardTheme: CardThemeData(
      color: AppColors.blush, elevation: 0, margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.maroonDeep, height: 72,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 28, color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.pink)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.poppins(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? AppColors.coral : AppColors.pink)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.blushSelected : AppColors.blush),
      foregroundColor: const WidgetStatePropertyAll(AppColors.maroon),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      side: const WidgetStatePropertyAll(BorderSide.none),
    )),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.coral),
  );
}
```

### 3.4 Reusable widgets

| Widget | What it is | Used on |
|---|---|---|
| `PoleLogo` | "POLE" (`logoRed`) + "POSITION" (`pink`) | Home |
| `ScreenTitle` | Uppercase page title, shrinks for long titles, optional season pill on the right | All screens |
| `SectionHeading` | White uppercase heading (RACE, RESULTS) | All screens |
| `SeasonPill` | `blush` pill with the season and a dropdown | Season-based screens |
| `RaceCard` | Flag + short event name + "Round N · season"; selected state with border | Race carousel |
| `RaceCarousel` | Horizontal list of `RaceCard`, keeps the selected race in view | Home, Race analysis, Predictions |
| `AccordionSection` | `blush` card, radius 20, title + rotating chevron, animated open/close (`AnimatedSize`), body of `AccordionRow`s. Built by hand rather than with `ExpansionTile`, to get the prototype's shape | Analytics hub, Prediction hub |
| `AccordionRow` | Row inside an accordion: optional avatar, uppercase text in `mutedOnCard`, divider below, tap → navigate | Accordion bodies |
| `ShortcutRow` | Accordion-style row that navigates directly (no expanding) | Home quick access |
| `DriverAvatar` | Circle in the team colour with the driver code; sizes 40 / 64 | Lists, headers, podium |
| `TeamBadge` | Same idea for teams (team initials) | Team lists and headers |
| `StatTile` | Small `blush` card: label + big number | Driver, team, compare screens |
| `StatChartCard` | `chartSurface` card with a title, subtitle and a chart child; wrappers `PositionLineChart` (reversed y-axis), `PointsLineChart` (multi-series with labels), `SeasonBarChart` | Driver, team, compare screens |
| `ResultsTable` | Table card with `headerRed` column headers and `mutedOnCard` rows | Race analysis, Standings |
| `ProbabilityBarRow` | Rank, avatar, name, horizontal bar (`coral` on `blushSelected`), percentage | Probability visualization, Race winner |
| `PodiumView` | Three `coral` blocks of different heights with avatar, name and chance | Podium finish, Home preview |
| `SegmentedTabs` | Pill segmented control (Winner/Podium, Drivers/Teams, Qualifying/Race) | Several |
| `DisclaimerBanner` | Small `blush` banner with info icon and text | Prediction screens, Prediction history |
| `LoadingView` / `ErrorView` / `EmptyView` | Standard states | All data screens |
| `AppBottomNav` | `NavigationBar` with the 5 tabs (4 + Fantasy), one navigation stack per tab | App shell |

### 3.5 Build order (suggested)

1. Theme files, `AppBottomNav` with four placeholder tabs.
2. `ApiClient` + models, tested against the running backend.
3. Shared widgets: `ScreenTitle`, `SectionHeading`, `RaceCard`/`RaceCarousel`, `AccordionSection`, state views.
4. Screens in order of importance for the FYP: Home → Prediction hub → Race winner / Podium / Probability → Race analysis → Standings → Compare drivers → Driver and team details → Insights / History → Profile.
