# Driver photos and team logos (optional)

Put PNG files in these two folders. The app shows a picture when its file exists and the initials avatar when it doesn't, so you can add them one at a time.
After adding or renaming files, stop the app and start it again (a hot reload does not pick up new assets). For the APK, build it again.

## Picture tips

- **Driver photos** (`drivers/`): square PNG with a **transparent background**, about 256 × 256 px, head and shoulders with the face in the upper half (the circle is cropped from the centre, aligned to the top). The app fills the circle behind the photo with the team colour, so don't add a background or border.
- **Team logos** (`teams/`): PNG with a transparent background, about 256 px wide; the app shows it on a white rounded square with a border in the team colour.
- Keep each file under ~100 KB so the app stays small.

## Drivers: `drivers/<CODE>.png` (capital letters)

2026 grid (shown most often):

| File | Driver | 2026 team |
|---|---|---|
| `ALB.png` | Alexander Albon | Williams |
| `ALO.png` | Fernando Alonso | Aston Martin |
| `ANT.png` | Andrea Kimi Antonelli | Mercedes |
| `BEA.png` | Oliver Bearman | Haas F1 Team |
| `BOR.png` | Gabriel Bortoleto | Audi |
| `BOT.png` | Valtteri Bottas | Cadillac F1 Team |
| `CAM.png` | Rafael Camara | Haas F1 Team |
| `COL.png` | Franco Colapinto | Alpine |
| `GAS.png` | Pierre Gasly | Alpine |
| `HAD.png` | Isack Hadjar | Red Bull Racing |
| `HAM.png` | Lewis Hamilton | Ferrari |
| `HIR.png` | Ryo Hirakawa | Haas F1 Team |
| `HUL.png` | Nico Hülkenberg | Audi |
| `LAW.png` | Liam Lawson | Red Bull Racing |
| `LEC.png` | Charles Leclerc | Ferrari |
| `LIN.png` | Arvid Lindblad | Racing Bulls |
| `NOR.png` | Lando Norris | McLaren |
| `OCO.png` | Esteban Ocon | Haas F1 Team |
| `PER.png` | Sergio Pérez | Cadillac F1 Team |
| `PIA.png` | Oscar Piastri | McLaren |
| `RUS.png` | George Russell | Mercedes |
| `SAI.png` | Carlos Sainz | Williams |
| `STR.png` | Lance Stroll | Aston Martin |
| `TSU.png` | Yuki Tsunoda | Racing Bulls |
| `VER.png` | Max Verstappen | Red Bull Racing |

Earlier seasons only (2021–2025, optional):

| File | Driver | Last season |
|---|---|---|
| `DEV.png` | Nyck De Vries | 2023 |
| `DOO.png` | Jack Doohan | 2025 |
| `GIO.png` | Antonio Giovinazzi | 2021 |
| `KUB.png` | Robert Kubica | 2021 |
| `LAT.png` | Nicholas Latifi | 2022 |
| `MAG.png` | Kevin Magnussen | 2024 |
| `MAZ.png` | Nikita Mazepin | 2021 |
| `MSC.png` | Mick Schumacher | 2022 |
| `RAI.png` | Kimi Räikkönen | 2021 |
| `RIC.png` | Daniel Ricciardo | 2024 |
| `SAR.png` | Logan Sargeant | 2024 |
| `VET.png` | Sebastian Vettel | 2022 |
| `ZHO.png` | Guanyu Zhou | 2024 |

## Teams: `teams/<name>.png` (lower case, spaces as `_`)

| File | Team in the data | Seasons |
|---|---|---|
| `alpine.png` | Alpine | 2021–2026 |
| `aston_martin.png` | Aston Martin | 2021–2026 |
| `audi.png` | Audi | 2026 |
| `cadillac_f1_team.png` | Cadillac F1 Team | 2026 |
| `ferrari.png` | Ferrari | 2021–2026 |
| `haas_f1_team.png` | Haas F1 Team | 2021–2026 |
| `mclaren.png` | McLaren | 2021–2026 |
| `mercedes.png` | Mercedes | 2021–2026 |
| `racing_bulls.png` | Racing Bulls | 2025–2026 |
| `red_bull_racing.png` | Red Bull Racing | 2021–2026 |
| `williams.png` | Williams | 2021–2026 |
| `kick_sauber.png` | Kick Sauber | 2024–2025 |
| `rb.png` | RB | 2024 |
| `alfa_romeo.png` | Alfa Romeo | 2022–2023 |
| `alphatauri.png` | AlphaTauri | 2021–2023 |
| `alfa_romeo_racing.png` | Alfa Romeo Racing | 2021 |

Old names of the same team (AlphaTauri / RB / Racing Bulls, Alfa Romeo Racing / Alfa Romeo / Kick Sauber / Audi) need their own file if you want a logo for those seasons.
