# Feature engineering for the backend.
# Copied from ml/model_training.ipynb (cells 8, 10-13) so the API builds
# features exactly the same way as the trained models expect.

import pandas as pd


def build_features(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()

    # Chronological order (stable sort keeps row order within each race)
    df = df.sort_values(['season', 'round'], kind='stable').reset_index(drop=True)

    # Pit-lane start (0) -> back of the grid for that race
    field_size = df.groupby(['season', 'round'])['driver'].transform('count')
    pit_lane = df['grid_position'] == 0
    df.loc[pit_lane, 'grid_position'] = field_size[pit_lane]

    # Previous finish within the same season
    df['previous_finish'] = (
        df.groupby(['season', 'driver'])['race_position']
          .shift(1)
    )

    # Average finishing position of the previous 3 races (same season)
    df['recent_avg_finish'] = (
        df.groupby(['season', 'driver'])['race_position']
          .transform(lambda x: x.shift(1).rolling(3, min_periods=1).mean())
    )

    # Driver championship points before the current race
    # (grouped by season AND driver so points reset at the start of every season)
    df['driver_points_before'] = (
        df.groupby(['season', 'driver'])['race_points']
          .transform(lambda x: x.cumsum().shift(1).fillna(0))
    )

    # Constructor championship points before the current race
    # (team points totalled per round first, then shifted by one round,
    # so a driver never gets a teammate's points from the same race)
    team_round = (
        df.groupby(['season', 'team', 'round'])['race_points']
          .sum()
          .reset_index()
          .sort_values(['season', 'team', 'round'])
    )
    team_round['constructor_points_before'] = (
        team_round.groupby(['season', 'team'])['race_points']
          .transform(lambda x: x.cumsum().shift(1).fillna(0))
    )
    df = df.merge(
        team_round[['season', 'team', 'round', 'constructor_points_before']],
        on=['season', 'team', 'round'],
        how='left'
    )

    # Flags for drivers with no race history yet this season
    # (created BEFORE missing values are filled, so the information is kept)
    df['no_previous_finish'] = df['previous_finish'].isnull().astype(int)
    df['no_recent_history'] = df['recent_avg_finish'].isnull().astype(int)

    return df


# ---------- Qualifying prediction (ml/qualifying_models.ipynb, section 5) ----------

# The event name identifies the circuit for the circuit feature. In 2026 two names
# changed: the Barcelona circuit hosts the "Barcelona Grand Prix", and the
# "Spanish Grand Prix" moved to a new circuit in Madrid. 2021-2025 are unaffected.
# The new names also apply to the seasons after 2026.
CIRCUIT_ALIASES = {
    'Barcelona Grand Prix': 'Spanish Grand Prix',
    'Spanish Grand Prix': 'Spanish Grand Prix (Madrid)',
}


def circuit_of(season, event):
    return CIRCUIT_ALIASES.get(event, event) if int(season) >= 2026 else event


def build_quali_features(df: pd.DataFrame) -> pd.DataFrame:
    """Race features plus the pre-qualifying features: nothing from the same
    qualifying session or race is used."""
    df = build_features(df)
    by_driver = df.groupby(['season', 'driver'])

    # Qualifying history (same season)
    df['previous_quali'] = by_driver['qualifying_position'].shift(1)
    df['recent_avg_quali'] = by_driver['qualifying_position'].transform(
        lambda x: x.shift(1).rolling(3, min_periods=1).mean())

    # Driver's average qualifying position at the same circuit in EARLIER seasons
    df['circuit'] = [circuit_of(s, e) for s, e in zip(df['season'], df['event'])]
    df['circuit_avg_quali'] = (
        df.groupby(['driver', 'circuit'])['qualifying_position']
          .transform(lambda x: x.shift(1).expanding().mean())
    )
    df['no_circuit_history'] = df['circuit_avg_quali'].isnull().astype(int)
    return df
