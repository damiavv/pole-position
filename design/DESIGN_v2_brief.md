# Pole Position — Interface Redesign Brief (v2)

Goal: a **user-centred, beginner-friendly** F1 app that still feels like Formula 1. This replaces the visual direction of the first prototype. The app's features, data and API stay the same; only the interface changes.

---

## 1. Who we design for

| Persona | Who they are | What they need |
|---|---|---|
| **New fan** | Started watching recently (e.g. through Drive to Survive). Doesn't know terms like "pole", "DNF" or "constructor". | Plain language, explanations on demand, one clear answer per screen |
| **Fantasy / prediction player** | Watches most races, plays fantasy or predicts with friends. | Who's likely to do well this weekend and *why*, quick driver comparisons |
| **Stats fan** | Follows closely, enjoys numbers. | Detailed stats and charts, filters, season comparisons |

Design for the **new fan first**, and let the other two go deeper with "Show details", filters and comparison tools.

---

## 2. Design principles

1. **One question per screen.** Every screen answers one clear question ("Who will win this race?", "How is Norris doing this season?"). Write that question as the screen or card title.
2. **Simple first, details on tap (progressive disclosure).** Show the answer in one glance, put tables and extra charts behind "Show details".
3. **Plain language with built-in help.** Every F1 term that a beginner might not know has a small "?" that opens a one-sentence explanation (glossary in section 7).
4. **No hidden navigation.** Don't use accordion dropdowns as menus (the first prototype did). Show the options directly as cards, tabs or chips.
5. **Predictions are honest.** Always show chances (not certainties), a plain-words reason, and the model's track record.
6. **Accessible.** Text contrast at least 4.5:1, touch targets at least 48 dp, works with larger system text, and colour is never the only signal (team colour always comes with the team's short name or the driver code).

---

## 3. Visual theme: "race-weekend broadcast"

Inspired by F1 TV graphics (timing tower, position boxes, team-colour stripes), without copying official F1 branding, logos or fonts.

**Colours (dark theme, default)**

| Token | Hex | Use |
|---|---|---|
| `background` | `#121218` | App background (carbon black) |
| `surface` | `#1E1E28` | Cards |
| `surfaceRaised` | `#2A2A36` | Selected card, bottom sheet |
| `primary` | `#E63946` | Racing red: main buttons, selected tab, highlights |
| `onPrimary` | `#FFFFFF` | Text on red |
| `textPrimary` | `#F5F5F7` | Main text |
| `textSecondary` | `#A0A0B0` | Labels, dates |
| `success` | `#2EC4B6` | "Correct prediction", positions gained |
| `warning` | `#FFB703` | Positions lost, "outside chance" |
| Team colours | per team | 4 dp vertical stripe on driver rows, initials avatar background |

Optional light theme: background `#F6F6F9`, surface `#FFFFFF`, same red.

**Typography (free Google Fonts)**
- Headings, position numbers: **Barlow Condensed** SemiBold / Bold (sporty, condensed like timing graphics)
- Body text: **Inter** Regular / Medium
- Numbers in tables use tabular figures so columns line up

**Shapes and motifs**
- Cards: 16 dp corner radius, no heavy shadows
- **Position box**: a small square with the position number (like the TV timing tower), red for P1–P3
- **Team stripe**: thin vertical bar in team colour at the left edge of every driver row
- Driver avatar: initials in a circle with the team colour (no official photos)
- Checkered pattern only as a small accent (e.g. finished race badge), never as a background
- Country flags as small round icons next to race names

---

## 4. Navigation

Bottom navigation with **4 tabs**, with labels under the icons (icons alone confuse beginners):

| Tab | Icon | Purpose |
|---|---|---|
| **Home** | house | This race weekend at a glance |
| **Races** | flag | Calendar, race results, race analysis |
| **Drivers & Teams** | helmet / people | Driver and team stats, comparison |
| **Predict** | crystal ball / target | Race predictions, insights, history (Fantasy Mode later goes here or as a 5th tab) |

**Profile and settings** open from an avatar button at the top right of Home (favourite driver/team, default season, experience level, theme).

A **season selector** chip sits at the top of Races, Drivers & Teams and Predict, and stays in sync across tabs.

---

## 5. First launch (onboarding, 3 short screens, skippable)

1. **"How well do you know F1?"** New / Casual / Expert. This sets how much explanation the app shows (Beginner mode on for New).
2. **"Pick your favourite driver and team"** (optional). They get highlighted everywhere.
3. **"How predictions work"** one card: "We estimate each driver's chances using qualifying and recent form. They're estimates, not guarantees." → Start.

---

## 6. Screens

### Home: "This race weekend"
- **Hero race card**: next (or latest) race, flag, circuit, date, and a weekend timeline: Practice → Qualifying → Race, with the current stage highlighted.
- **Prediction preview card**: "Who will win?" with the top 3 drivers and win chance bars, and a "See full prediction" button. Before qualifying, it shows "Predictions unlock after qualifying".
- **Your driver card** (if a favourite is set): last result, championship position, "View stats".
- **Championship snapshot**: top 3 drivers and top 3 teams with points.
- **"New to F1?" card** (Beginner mode): "What is a Grand Prix weekend?", opens a short explainer.

### Races tab
- **Calendar list**: each race as a card (flag, name, date, status: Finished / Next / Upcoming). Finished races show the winner's initials avatar.
- **Race detail** (opened from a card), with tabs at the top: **Result | Qualifying | Analysis**
  - Result: timing-tower style list (position box, team stripe, driver, team short name, gap). Tap a row for details. Badges for "+5 places" / "DNF" with "?" help.
  - Qualifying: grid order with pole highlighted.
  - Analysis: "Who gained the most places?" chart, start vs finish comparison.

### Drivers & Teams tab
- Segmented switch: **Drivers | Teams**, then a searchable list (favourite pinned at top).
- **Driver page**:
  - Header: initials avatar, name, team, number, championship position.
  - Summary tiles: Points, Wins, Podiums, Average finish (each with "?").
  - Chart: "How has [driver] finished this season?" line chart with P1 at the top and the axis labelled "Position (P1 = best)".
  - "Show details": results table, qualifying vs finish, season comparison.
  - Button: "Compare with another driver".
- **Team page**: same structure (points over the season, both drivers' results).
- **Compare**: pick 2 drivers → side-by-side tiles and one combined chart, with a one-sentence plain-language summary ("Norris has finished ahead of Piastri in 12 of 20 races").

### Predict tab
- **Race picker** at the top (defaults to the next race).
- **Winner prediction**: ranked list with a win chance bar for each driver, and a label: **Favourite** (top pick), **Contender**, **Outside chance**. Chances add up to 100%.
- **Podium prediction**: podium graphic for the top 3, then the ranked list of podium chances.
- **"Why?" (prediction insights)**: tap a driver to see 2–3 plain-word reasons from the feature values, e.g. "Starting P2", "Finished top 3 in the last 3 races", "Team is 2nd in the championship".
- **Track record card**: "Our top pick won X of Y races this season" with a link to Prediction history.
- **Prediction history**: each past race shows predicted winner vs actual winner, with a ✓ / ✗ badge.
- **What-if tool** (keep, clearly labelled "Try it: change the grid"): drag drivers on the grid and watch chances update. Nothing is saved.
- A short note at the bottom of every prediction: "Estimates based on past data. Races can be affected by crashes, weather and strategy."

### Profile / settings (from the avatar)
- Favourite driver and team, default season, experience level (turns Beginner mode explanations on or off), light/dark theme, glossary, about the prediction model.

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
| Points | Awarded to the top 10 finishers; they decide the championships. |
| Win chance | Our model's estimate of how likely a driver is to win, based on past races. |

---

## 8. States and feedback

- **Loading**: skeleton cards (grey shapes) instead of spinners.
- **Empty**: friendly message + next step, e.g. "No predictions yet. Predictions appear after qualifying."
- **Error**: short message + "Try again" button (already built; keep it).
- **Feedback**: brief snackbar when a favourite is saved.

---

## 9. Mapping to the first prototype

| First prototype | v2 |
|---|---|
| Maroon + pink theme | Carbon black + racing red, team colours as accents |
| Accordion dropdowns as menus | Direct cards, tabs and segmented switches |
| Icon-only bottom bar | Icons with labels |
| Official driver photos and team logos | Initials avatars in team colours |
| Probabilities without explanation | Chances that add up to 100%, labels, "Why?" reasons, track record |
| Pole / top-10 qualifying predictions | Hidden until the qualifying models exist (roadmap) |
| Practice tab in driver stats | Removed (no practice data) |
