# Pole Position — Design (v2)

This document defines the interface of the Pole Position Flutter app. **Version 2 (2026-12-22)** follows the redesign brief in `design/DESIGN_v2_brief.md`: a user-centred, beginner-friendly "race-weekend broadcast" look. It replaces the first prototype's maroon-and-pink direction (`design/1.png`–`8.png`, now kept only as history).

**Only the interface changes.** The features, the data and the backend API stay the same. Every screen below lists the endpoints it uses; all of them already exist. Where the brief asks for something the data does not have, section 9 says what the app shows instead.

---

## 1. Users and principles

Design for the **new fan first**, and let the other two personas go deeper through "Show details", filters and comparisons.

| Persona | Needs |
|---|---|
| **New fan** (recent viewer, doesn't know "pole", "DNF", "constructor") | Plain language, help on demand, one clear answer per screen |
| **Fantasy / prediction player** | Who's likely to do well this weekend and why; quick comparisons |
| **Stats fan** | Detailed stats, charts, filters, season comparisons |

Principles (from the brief):
1. **One question per screen.** The screen or card title is the question it answers ("Who will win this race?").
2. **Simple first, details on tap.** The answer at a glance; tables and extra charts behind "Show details".
3. **Plain language with built-in help.** Every beginner term has a small "?" that opens a one-sentence explanation (glossary, section 7).
4. **No hidden navigation.** No accordion menus. Options are shown directly as cards, tabs, chips or segmented switches.
5. **Honest predictions.** Always chances (never certainties), a plain-words reason and the model's track record.
6. **Accessible.** Text contrast ≥ 4.5:1, touch targets ≥ 48 dp, works with larger system text, and colour is never the only signal (team colour always comes with the driver code or team short name).

---

## 2. Theme: "race-weekend broadcast"

Inspired by TV timing graphics (timing tower, position boxes, team-colour stripes), **without** official F1 branding, logos or fonts.

### 2.1 Colours (dark theme; light theme below)

| Token | Hex | Use |
|---|---|---|
| `background` | `#121218` | App background (carbon black) |
| `surface` | `#1E1E28` | Cards, bottom navigation bar |
| `surfaceRaised` | `#2A2A36` | Selected card, bottom sheet, empty bar track, skeleton shapes |
| `primary` | `#912046` | Dark red (since 2027-01-02, my choice): chance bars, selected tab, borders, icons |
| `primaryStrong` | `#912046` | Red **fills with white text** (buttons, P1–P3 position boxes) — see contrast |
| `primaryText` | `#D64C7C` | Red **text** on dark backgrounds (links, "Favourite" label) |
| `onPrimary` | `#FFFFFF` | Text on red |
| `textPrimary` | `#F5F5F7` | Main text |
| `textSecondary` | `#A0A0B0` | Labels, dates, captions |
| `divider` | `#33333F` | Lines between rows (decorative only) |
| `success` | `#2EC4B6` | Correct prediction, places gained |
| `warning` | `#FFB703` | Places lost, "Outside chance" |

**Contrast checks (WCAG ratio):**

| Text / background | `background` | `surface` | `surfaceRaised` |
|---|---|---|---|
| `textPrimary` | 17.1 | 15.2 | 13.0 |
| `textSecondary` | 7.2 | 6.4 | 5.5 |
| `primaryText` | 4.6 | 4.1 | 3.5 |
| `success` | 8.6 | 7.6 | 6.5 |
| `warning` | 10.7 | 9.5 | 8.1 |
| `primary` (`#912046`) | 2.2 | 2.0 | 1.7 |

- `primary` is only **2.0 on dark cards** (my choice of colour), so it is used for fills, bars, borders and icons, **never for text on dark**. Values are always written next to the bars. The selected tab has an `#EDC5D3` icon on a 25% `#EDC5D3` pill on dark. Text, links, line charts and the favourite star use `primaryText` (4.1 on cards, a little under the 4.5 guideline for small text).
- White text on `primary` / `primaryStrong` is 8.4:1. Both tokens now have the same value.
- `success` and `warning` badges use dark text (`background`) on the colour: 8.6 and 10.7.

**Team colours** (unchanged from v1; dataset team names): used for the 4 dp **team stripe** on driver rows, the initials-avatar background and chart lines. Text on a team colour is black or white, whichever reads better (`AppColors.onColor`).

| Team (dataset name) | Hex |
|---|---|
| Red Bull Racing | `#3671C6` |
| Ferrari | `#E8002D` |
| Mercedes | `#00A19C` |
| McLaren | `#FF8000` |
| Aston Martin | `#229971` |
| Alpine | `#0093CC` |
| Williams | `#1868DB` |
| Haas F1 Team | `#7D8285` |
| AlphaTauri / RB / Racing Bulls | `#2B4562` / `#6692FF` / `#6692FF` |
| Alfa Romeo Racing / Alfa Romeo / Kick Sauber / Audi | `#B12039` / `#B12039` / `#01A10E` / `#9B1B30` |
| Cadillac F1 Team | `#3C3C3C` (approximate; lightened to `#8A8A96` for lines and stripes on dark, see 2.4) |

**Light theme (added 2027-01-01 at the user's request).** Profile → **Appearance**: Dark (default) / Light / Same as device (follows the phone; saved on the device as `theme_mode`). Same token names; `AppColors` returns the colour of the current theme and the app rebuilds every screen when it changes (tab stacks are kept).

| Token | Light hex | Contrast on `background` / `surface` / `surfaceRaised` |
|---|---|---|
| `background` | `#F4F4F7` | – |
| `surface` | `#FFFFFF` | – |
| `surfaceRaised` | `#E9E9EF` | – |
| `primary` | `#912046` | 7.7 / 8.4 / 6.9 |
| `primaryStrong` | `#912046` | white text on it 8.4 |
| `primaryText` | `#912046` | 7.7 / 8.4 / 6.9 |
| `textPrimary` | `#15151E` | 16.5 / 18.1 / 15.0 |
| `textSecondary` | `#575768` | 6.4 / 7.1 / 5.9 |
| `divider` | `#D9D9E1` | decorative |
| `success` | `#0B7A6F` | 4.8 / 5.2 / 4.3; white text on it 5.2 |
| `warning` | `#A35200` | 5.1 / 5.6 / 4.6; white text on it 5.6 |
| `gain` (places-gained arrow) | `#1A7F37` (dark theme `#3DDC84`) | 4.6 / 5.1 / 4.2 |

Badge text on `success` / `warning` is white or near-black, whichever contrasts more (`AppColors.readableOn`). Team colours are the same in both themes; very dark team colours are lightened only on the dark theme.

### 2.2 Typography (free Google Fonts, via `google_fonts`)

| Style | Font | Size / weight | Use |
|---|---|---|---|
| Screen title | Barlow Condensed | 30 sp Bold, uppercase | "THIS RACE WEEKEND" |
| Section / card title | Barlow Condensed | 20 sp SemiBold, uppercase | "WHO WILL WIN?" |
| Position number | Barlow Condensed | 16–20 sp Bold, tabular figures | Position box, big chances |
| Big number | Barlow Condensed | 32–40 sp Bold, tabular figures | Stat tiles, win chance |
| Body | Inter | 14 sp Regular | Text |
| Label | Inter | 14 sp Medium | Buttons, chips, driver names |
| Caption | Inter | 12 sp Regular, `textSecondary` | Dates, notes |

Numbers in tables and stat tiles use **tabular figures** (`FontFeature.tabularFigures()`) so columns line up. All text scales with the system text size; rows grow instead of clipping.

### 2.3 Shapes and motifs

| Element | Spec |
|---|---|
| Card | `surface`, 16 dp radius, no shadow, 16 dp padding |
| Position box | Square, 28–32 dp, 6 dp radius, number in Barlow Condensed Bold. **P1–P3: `primaryStrong` with white text**; others: `surfaceRaised` with `textPrimary`. Semantics label "Position N" |
| Team stripe | 4 dp vertical bar in the team colour at the left edge of every driver row, full row height |
| Initials avatar | Circle in the team colour with the driver code (no photos); 36 dp in lists, 64 dp in headers; favourite = 2 dp `primary` ring |
| Chance bar | 8 dp tall rounded bar, `primary` on `surfaceRaised`, percentage to the right in tabular figures |
| "?" help | 20 dp outlined "?" icon (48 dp touch area) next to a term; opens a bottom sheet with the term and one sentence from the glossary |
| Badges | Small rounded labels: `success` "+5 places", `warning` "−3 places", `surfaceRaised` "DNS"; always text, never colour alone |
| Places gained (race result) | Arrow + number right after the position box: green (`gain` `#3DDC84`) up-arrow = places gained, red (`primaryText`) down-arrow = places lost, grey dash = same place (changed at the user's request, 2027-01-01) |
| Checkered pattern | Only as a small accent (finished-race badge), never as a background |
| Flags | Small round flag next to race names (emoji flag in a circle; event name → country map in the app) |

Spacing: 4 dp grid (`xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 20 screen margin, `xxl` 28 between sections).

### 2.4 Charts (fl_chart)

- Chart cards are normal `surface` cards; grid lines `divider`, axis labels `textSecondary` 11 sp.
- Single-series lines and bars use `primary`; multi-series use team colours, with a direct text label at the line end and solid vs dashed lines for teammates (colour is never the only signal).
- Very dark team colours (luminance below the card's) are lightened for lines/stripes so they stay visible on `surface`.
- Position charts put **P1 at the top** and label the axis "Position (P1 = best)".

---

## 3. Navigation

Bottom navigation bar with **icons and labels**, background `surface`, selected item with a red indicator pill (`navIcon` icon on a see-through `navSelected` pill of the same colour: `#EDC5D3` at 25% on dark, `#912046` at 22% on light) + `textPrimary` label, others `textSecondary`. Each tab keeps its own navigation stack (switching tabs keeps your place; Android back pops the current tab first).

| Tab | Icon | Purpose |
|---|---|---|
| **Home** | `home_rounded` | This race weekend at a glance |
| **Races** | `flag_rounded` | Calendar, race results, qualifying, race analysis |
| **Drivers** (page title "Drivers & Teams") | `groups_rounded` | Driver and team stats, standings, comparison |
| **Predict** | `insights_rounded` | Qualifying and race predictions, insights, history, what-if |
| **Fantasy** | `stars_rounded` | Fantasy Mode (built in Feature 2; the brief allows it as a 5th tab) |

- **Profile and settings** open from an **avatar button at the top right of Home** (no Profile tab). A search button sits next to it.
- A **season chip** ("2026 ▾") sits at the top of Races, Drivers & Teams and Predict. It is shared app state, so changing it on one tab changes it on all of them.

---

## 4. First launch (onboarding)

Three short screens, skippable ("Skip" top right), shown once (stored with `shared_preferences`; can be reopened from Profile).

1. **"How well do you know F1?"** New / Casual / Expert. New turns **Beginner mode** on (extra explainer cards and the "New to F1?" card); Casual and Expert turn it off. "?" help icons are always available.
2. **"Pick your favourite driver and team"** (optional). Highlighted everywhere (avatar ring, pinned at the top of lists).
3. **"How predictions work"**: "We estimate each driver's chances using qualifying and recent form. They're estimates, not guarantees." → **Start**.

**Built (step 7):** `screens/onboarding/onboarding_screen.dart`, drawn over the tab shell (tabs keep their pages). Step dots + "Step N of 3", Skip (steps 1–2), Back / Next / Start. Step 1 = three choice cards (saved at once as the experience level); step 2 = driver tiles (avatar + surname) and team tiles from the latest standings, tap again to remove; step 3 = four points (before qualifying, after qualifying, track record, what-if grid) + "not for betting". Start or Skip saves `intro_done`; Skip leaves the level unchosen (Beginner mode on). Android back does nothing on the introduction. Profile → Learn → "Show the introduction again".

---

## 5. Screens

Common to every data screen: skeleton loading, empty and error states (section 8). Every prediction screen ends with the note: **"Estimates based on past data. Races can be affected by crashes, weather and strategy."** Prediction screens for an unseen season (2026) also say the models never saw that season; for 2021–2025 they say those races were used for training.

### 5.1 Home — "This race weekend"

- Header: logo, search button, profile avatar button.
- **Hero race card**: latest race of the latest season (or the next race when a schedule is loaded), flag, event name, "Round N · season", status badge, and a **weekend timeline** Practice → Qualifying → Race with the current stage highlighted (a finished race shows all three done).
- **"Who will win?"** prediction preview: top 3 drivers with win-chance bars + "See full prediction". Before qualifying: "Predictions unlock after qualifying" (plus the qualifying preview, Stage 1).
- **"Who won?"** result line for a finished race (winner + podium), "Full result".
- **Your driver** card (if a favourite is set): last result, championship position, "View stats".
- **Championship snapshot**: top 3 drivers and top 3 teams with points, "Full standings".
- **"New to F1?"** card (Beginner mode only): "What is a Grand Prix weekend?" → short explainer sheet.
- Endpoints: `/seasons`, `/seasons/{season}/races`, `/predict/{season}/{round}`, `/results/{season}/{round}`, `/standings/drivers/{season}`, `/standings/teams/{season}`, `/drivers/{code}`.

**Search** (from the header): one field, results grouped as Drivers, Teams, Races (from lists already loaded; no new endpoint).

### 5.2 Races

- **Calendar list**: one card per race of the selected season: flag, event name, "Round N", status (**Finished** / **Next** / **Upcoming**). Finished races show the winner's initials avatar.
- **Track shapes:** each calendar card shows the circuit outline (`TrackShape`, 64x52) before the winner's avatar. The race page and all prediction pages start with a race card (`RaceHeader`: flag, event name, season and round, circuit name, track 120x96). Outlines: f1-circuits dataset (MIT, credited in Profile), current layouts.
- **Race detail** with tabs **Result | Qualifying | Analysis**:
  - **Result**: timing-tower list: position box, places-gained arrow + number, team stripe, avatar, driver, team short name, points; "DNS" badge. Tap a row → driver page.
  - **Qualifying**: qualifying order with pole highlighted ("?" for pole and grid); grid position shown when it differs (penalties, pit-lane starts).
  - **Analysis**: "Who gained the most places?" bar chart (grid − finish) and a start-vs-finish list.
- Endpoints: `/seasons/{season}/races`, `/results/{season}/{round}`.

### 5.3 Drivers & Teams

- Segmented switch **Drivers | Teams**, search field, then the list in **championship order** (position box, team stripe, avatar, name, team, points). The favourite is pinned at the top.
- **Standings** ("Full standings" here and on Home): the same list with an "After round N" slider (`?after_round=N`) and the note "Grand Prix points only. Sprint points are not included."
- **Driver page**: header (64 dp avatar, name, team, championship position); summary tiles Points, Wins, Podiums, Average finish, each with "?"; chart **"How has [driver] finished this season?"** (finishing position per round, P1 at the top, axis "Position (P1 = best)"); **Show details**: results table (qualifying, grid, finish, points per round), points progression, wins/podiums/poles per season; button **"Compare with another driver"**.
- **Team page**: same structure: tiles (Points, Wins, Podiums, Constructor position), "How have [team]'s points grown this season?" chart, both drivers' results, earlier/later team names; Show details: points by round vs the top teams, wins and podiums per season.
- **Compare**: pick 2 drivers → side-by-side tiles, one combined chart, and a one-sentence summary ("Norris finished ahead of Piastri in 14 of 24 races").
- Endpoints: `/standings/drivers/{season}`, `/standings/teams/{season}`, `/drivers/{code}?season=`, `/teams/{team}?season=`, `/compare/drivers/{season}?drivers=A,B`.

### 5.4 Predict

- **Race picker** at the top (defaults to the latest race), shared with Home.
- Options shown directly as cards (no accordions), in race-weekend order:
  - **Stage 1 · before qualifying — "Who will take pole?"** Pole chances (add up to 100%) and the predicted top 10 (each 0–100%). Past races show "Qualified PN" and the result line. Note: pole is hard to predict.
  - **Stage 2 · after qualifying — "Who will win?"** Ranked list with win-chance bars (add up to 100%) and a label: **Favourite** (top pick), **Contender** (10% or more), **Outside chance** (under 10%).
  - **"Who will finish on the podium?"** Podium graphic for the 3 highest podium chances (labelled "Most likely podium", not P1–P3), then the ranked podium chances.
  - **"Why?"**: tap a driver to see 2–3 plain-word reasons from the model inputs ("Starting P2", "Finished top 3 in the last race", "Team has 512 points"), plus "What the model looks at" (feature importance) and accuracy on test data.
  - **Track record card**: "Our top pick won X of Y races this season" → **Prediction history**: each past race with predicted vs actual winner and a ✓ / ✗ badge, podium hits, "Unseen season" note for 2026.
  - **What-if tool** — "Try it: change the grid" (clearly labelled "Not a real race"): Stage 1 predict qualifying from the line-up, "Use predicted order as qualifying order", drag drivers to change the grid, Stage 2 predict. Nothing is saved.
- **Built (step 5):** each card shows a short preview and one link: "Pole chances" (+ "Predicted top 10"), "All drivers" (win list with FAVOURITE / CONTENDER / OUTSIDE CHANCE badges), "Podium chances" (podium graphic + all podium chances, 0–100% bars), "See why" (top 3 with a one-line reason each), "Prediction history" (track record "14/23", podium hits, UNSEEN SEASON badge; training seasons explain why there is no record), "What-if grid" (NOT A REAL RACE badge). The old separate "Probability visualization" page was removed: the winner and podium pages now list every driver.
- Endpoints: `/predict/qualifying/{season}/{round}`, `/predict/{season}/{round}`, `/model/info`, `/predictions/history/{season}`, `POST /predict/qualifying/upcoming`, `POST /predict/upcoming` (`save=false`).

### 5.5 Fantasy (Feature 2; one team through the season since 2027-01-02)

**One team through the season:** each race opens with the team of the closest earlier saved race filled in; changes are free and unlimited, prices are those of the new race. Hub: sign in, season total vs suggested team, "Your team" card (avatars, button to the next race), races in calendar order styled like the Races tab (next race = red border). Race screen: ("Your team from round N" card with the number of changes, drivers not racing, over-budget message, "Back to my round N team"; budget card, Suggested team, drivers with predicted points + one-line reason, constructor, sticky save bar, locked result with points breakdown), "How it works" scoring guide, sign in / create account. Always "Fantasy Mode", never the official game's name; single player. Endpoints: `/fantasy/rules`, `/fantasy/me`, `/fantasy/{season}`, `/fantasy/{season}/{round}`, `PUT /fantasy/{season}/{round}/team`.

### 5.6 Profile and settings (from the Home avatar)

Account (Fantasy Mode sign in / sign out), favourite driver and team, default season, **experience level** (New / Casual / Expert → Beginner mode on/off), glossary, about the prediction model (data, models, accuracy, limits), data and credits (FastF1, seasons), "Show the introduction again", app version. A snackbar confirms saved favourites.

**Built (step 6):** sections **Your favourites** (driver, team; snackbar "Favourite driver saved: …"), **Settings** (Experience level: New to F1 / Casual fan / Expert, shown as "… · Beginner mode on/off", pref `experience_level`, not chosen = Beginner mode on; Default season; Appearance), **Learn** (Glossary page with all section 7 terms, About the predictions, Data and methodology, which now also describes the qualifying models), Data and credits + app version. Beginner mode currently controls the Home "New to F1?" card. "Show the introduction again" (Learn section) reopens the introduction (step 7).

---

## 6. Shared widgets (Flutter)

| Widget | What it is |
|---|---|
| `PositionBox` | Position number in a square (red for P1–P3) |
| `TeamStripe` | Wraps a row and draws the 4 dp team-colour bar on its left edge |
| `DriverAvatar` / `TeamBadge` | Initials in the team colour (circle / rounded square); since 2027-01-01 a supplied driver photo (transparent background, on a circle filled with the team colour) or team logo (on white, team-colour border) replaces the initials when its PNG is in `assets/drivers/` or `assets/teams/` |
| `ChanceBar` | Red bar on `surfaceRaised` + percentage |
| `ProbabilityBarRow` | Rank box, team stripe, avatar, name, optional label/caption, `ChanceBar` |
| `HelpIcon` + `showHelp()` | "?" button that opens the glossary sentence in a bottom sheet |
| `BroadcastCard` (`BlushCard` kept as a name for existing code) | `surface` card, 16 dp radius |
| `ScreenTitle`, `SectionHeading`, `CardHeader` | Barlow Condensed titles |
| `SeasonPill` | Season chip with a menu |
| `SegmentedTabs` | Segmented switch |
| `StatTile` / `StatGrid` | Big number + label (+ optional "?") |
| `ResultsTable` | Timing-tower style table |
| `PodiumView` | "Most likely podium" blocks |
| `LoadingView` (skeleton), `EmptyView`, `ErrorView` (+ Try again), `FutureView` | States |
| `DisclaimerBanner` | Info note on prediction screens |

Theme files: `lib/theme/app_colors.dart` (tokens above + team colours), `app_spacing.dart`, `app_theme.dart` (`ThemeData`, Barlow Condensed + Inter), `lib/theme/glossary.dart` (section 7).

---

## 7. Glossary (for the "?" help)

| Term | One-sentence explanation |
|---|---|
| Grand Prix | One race weekend, ending with the main race on Sunday. |
| Qualifying | A timed session that decides the starting order for the race. |
| Pole position | Starting first on the grid, earned by the fastest qualifying lap. |
| Grid | The starting order of the cars. |
| Podium | Finishing in the top 3. |
| Constructor | A team, which builds the car and runs two drivers. |
| DNF | "Did not finish": the driver retired from the race. |
| DNS | "Did not start": the driver did not take part in the race. |
| Points | Awarded to the top 10 finishers; they decide the championships. |
| Win chance | Our model's estimate of how likely a driver is to win, based on past races. |
| Podium chance | Our model's estimate of how likely a driver is to finish in the top 3. |
| Places gained | How many places a driver moved up from their starting position to the finish. |
| Average finish | A driver's average finishing position over the season (lower is better). |

---

## 8. States and feedback

- **Loading**: skeleton cards (static `surfaceRaised` shapes) instead of spinners (no endless animation, which also keeps widget tests settling).
- **Empty**: friendly message + next step ("No predictions yet. Predictions appear after qualifying.").
- **Error**: short message + **Try again** (kept from v1).
- **Feedback**: brief snackbar when a favourite or setting is saved.

---

## 9. Decisions where the brief and the existing app/data differ

| Brief | v2 decision | Reason |
|---|---|---|
| 4 tabs, Fantasy "later, here or as a 5th tab" | **5 tabs** (Fantasy 5th) | Fantasy Mode is already built |
| "Pole / top-10 hidden until the qualifying models exist" | **Shown** as Stage 1 in Predict | The qualifying models exist (Feature 1) |
| Race dates on calendar / hero card | "Round N · season" | The race results have no dates; dates exist only for seasons loaded into `race_schedule` (Fantasy live mode), not for 2021–2026 |
| Practice in the weekend timeline | Shown as a stage label only | No practice data (removed in v1) |
| "Gap" column in results | **Points** column | No race times in the dataset |
| "DNF" badges | **"DNS"** only (no finishing position) | DNF/DSQ drivers get a back-of-field position in the data and can't be told apart from finishers |
| Optional light theme | **Built** (2027-01-01): Appearance setting Dark (default) / Light / Same as device | Added at the user's request; dark stays the default look |
| Favourite / Contender / Outside chance | Favourite = top pick; Contender ≥ 10%; Outside chance < 10% | Brief gives no thresholds |
| `primary` `#E63946` for everything red | `#912046` for everything red, with `primaryText` `#D64C7C` for text and links on dark | My choice (2027-01-02); `#912046` text is unreadable on dark cards |

---

## 10. Build order (v2 redesign, 2026-12-22)

One step at a time, with screenshots after each step:
1. Theme: colours, fonts, shared widgets (position box, team stripe, initials avatar, chance bar, "?" help).
2. Home (+ navigation shell, profile avatar button).
3. Races.
4. Drivers & Teams.
5. Predict.
6. Profile.
7. Onboarding.
