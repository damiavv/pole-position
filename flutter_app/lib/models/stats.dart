// Statistics: standings, driver/team details and driver comparison.
import 'json.dart';

class StandingRow {
  const StandingRow({
    required this.position,
    this.driver,
    this.driverName,
    required this.team,
    required this.points,
    required this.wins,
    required this.podiums,
  });
  final int position;
  final String? driver; // null in team standings
  final String? driverName;
  final String team;
  final double points;
  final int wins;
  final int podiums;

  factory StandingRow.fromJson(Json j) => StandingRow(
        position: asInt(j['position'])!,
        driver: j['driver'] as String?,
        driverName: j['driver_name'] as String?,
        team: j['team'] as String,
        points: asDouble0(j['points']),
        wins: asInt(j['wins']) ?? 0,
        podiums: asInt(j['podiums']) ?? 0,
      );
}

class Standings {
  const Standings({required this.season, required this.afterRound, required this.note, required this.rows});
  final int season;
  final int afterRound;
  final String note;
  final List<StandingRow> rows;

  factory Standings.fromJson(Json j) => Standings(
        season: asInt(j['season'])!,
        afterRound: asInt(j['after_round'])!,
        note: j['note'] as String? ?? '',
        rows: asList(j['standings']).map(StandingRow.fromJson).toList(),
      );
}

class DriverSeason {
  const DriverSeason({
    required this.season,
    required this.teams,
    this.championshipPosition,
    required this.races,
    required this.points,
    required this.wins,
    required this.podiums,
    required this.poles,
    this.bestFinish,
    this.avgFinish,
    this.avgGrid,
    this.avgQualifying,
  });
  final int season;
  final List<String> teams;
  final int? championshipPosition;
  final int races;
  final double points;
  final int wins;
  final int podiums;
  final int poles;
  final int? bestFinish;
  final double? avgFinish;
  final double? avgGrid;
  final double? avgQualifying;

  factory DriverSeason.fromJson(Json j) => DriverSeason(
        season: asInt(j['season'])!,
        teams: (j['teams'] as List? ?? const []).cast<String>(),
        championshipPosition: asInt(j['championship_position']),
        races: asInt(j['races']) ?? 0,
        points: asDouble0(j['points']),
        wins: asInt(j['wins']) ?? 0,
        podiums: asInt(j['podiums']) ?? 0,
        poles: asInt(j['poles']) ?? 0,
        bestFinish: asInt(j['best_finish']),
        avgFinish: asDouble(j['avg_finish']),
        avgGrid: asDouble(j['avg_grid']),
        avgQualifying: asDouble(j['avg_qualifying']),
      );
}

class DriverRound {
  const DriverRound({
    required this.round,
    required this.event,
    required this.team,
    this.qualifyingPosition,
    this.gridPosition,
    this.position,
    required this.points,
    required this.cumulativePoints,
  });
  final int round;
  final String event;
  final String team;
  final int? qualifyingPosition;
  final int? gridPosition;
  final int? position;
  final double points;
  final double cumulativePoints;

  factory DriverRound.fromJson(Json j) => DriverRound(
        round: asInt(j['round'])!,
        event: j['event'] as String,
        team: j['team'] as String? ?? '',
        qualifyingPosition: asInt(j['qualifying_position']),
        gridPosition: asInt(j['grid_position']),
        position: asInt(j['position']),
        points: asDouble0(j['points']),
        cumulativePoints: asDouble0(j['cumulative_points']),
      );
}

class DriverDetails {
  const DriverDetails({
    required this.driver,
    required this.driverName,
    required this.team,
    required this.note,
    required this.seasons,
    required this.selectedSeason,
    required this.rounds,
  });
  final String driver;
  final String driverName;
  final String team; // latest team
  final String note;
  final List<DriverSeason> seasons;
  final int selectedSeason;
  final List<DriverRound> rounds;

  DriverSeason? get selected {
    for (final s in seasons) {
      if (s.season == selectedSeason) return s;
    }
    return null;
  }

  factory DriverDetails.fromJson(Json j) => DriverDetails(
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        team: j['team'] as String? ?? '',
        note: j['note'] as String? ?? '',
        seasons: asList(j['seasons']).map(DriverSeason.fromJson).toList(),
        selectedSeason: asInt(j['selected_season'])!,
        rounds: asList(j['rounds']).map(DriverRound.fromJson).toList(),
      );
}

class TeamDriver {
  const TeamDriver({required this.driver, required this.driverName, required this.points, required this.races});
  final String driver;
  final String driverName;
  final double points;
  final int races;

  factory TeamDriver.fromJson(Json j) => TeamDriver(
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        points: asDouble0(j['points']),
        races: asInt(j['races']) ?? 0,
      );
}

class TeamSeason {
  const TeamSeason({
    required this.season,
    this.championshipPosition,
    required this.points,
    required this.wins,
    required this.podiums,
    required this.poles,
    required this.drivers,
  });
  final int season;
  final int? championshipPosition;
  final double points;
  final int wins;
  final int podiums;
  final int poles;
  final List<TeamDriver> drivers;

  factory TeamSeason.fromJson(Json j) => TeamSeason(
        season: asInt(j['season'])!,
        championshipPosition: asInt(j['championship_position']),
        points: asDouble0(j['points']),
        wins: asInt(j['wins']) ?? 0,
        podiums: asInt(j['podiums']) ?? 0,
        poles: asInt(j['poles']) ?? 0,
        drivers: asList(j['drivers']).map(TeamDriver.fromJson).toList(),
      );
}

class TeamRound {
  const TeamRound({
    required this.round,
    required this.event,
    required this.points,
    required this.cumulativePoints,
    this.positionAfterRound,
  });
  final int round;
  final String event;
  final double points;
  final double cumulativePoints;
  final int? positionAfterRound;

  factory TeamRound.fromJson(Json j) => TeamRound(
        round: asInt(j['round'])!,
        event: j['event'] as String,
        points: asDouble0(j['points']),
        cumulativePoints: asDouble0(j['cumulative_points']),
        positionAfterRound: asInt(j['position_after_round']),
      );
}

class TeamDetails {
  const TeamDetails({
    required this.team,
    required this.relatedNames,
    required this.note,
    required this.seasons,
    required this.selectedSeason,
    required this.rounds,
  });
  final String team;
  final List<String> relatedNames;
  final String note;
  final List<TeamSeason> seasons;
  final int selectedSeason;
  final List<TeamRound> rounds;

  TeamSeason? get selected {
    for (final s in seasons) {
      if (s.season == selectedSeason) return s;
    }
    return null;
  }

  factory TeamDetails.fromJson(Json j) => TeamDetails(
        team: j['team'] as String,
        relatedNames: (j['related_names'] as List? ?? const []).cast<String>(),
        note: j['note'] as String? ?? '',
        seasons: asList(j['seasons']).map(TeamSeason.fromJson).toList(),
        selectedSeason: asInt(j['selected_season'])!,
        rounds: asList(j['rounds']).map(TeamRound.fromJson).toList(),
      );
}

class CompareSummary {
  const CompareSummary({
    required this.races,
    required this.points,
    required this.wins,
    required this.podiums,
    this.bestFinish,
    this.avgFinish,
    this.avgGrid,
  });
  final int races;
  final double points;
  final int wins;
  final int podiums;
  final int? bestFinish;
  final double? avgFinish;
  final double? avgGrid;

  factory CompareSummary.fromJson(Json j) => CompareSummary(
        races: asInt(j['races']) ?? 0,
        points: asDouble0(j['points']),
        wins: asInt(j['wins']) ?? 0,
        podiums: asInt(j['podiums']) ?? 0,
        bestFinish: asInt(j['best_finish']),
        avgFinish: asDouble(j['avg_finish']),
        avgGrid: asDouble(j['avg_grid']),
      );
}

class ComparedRound {
  const ComparedRound({required this.round, required this.event, this.position, required this.points, required this.cumulativePoints});
  final int round;
  final String event;
  final int? position;
  final double points;
  final double cumulativePoints;

  factory ComparedRound.fromJson(Json j) => ComparedRound(
        round: asInt(j['round'])!,
        event: j['event'] as String,
        position: asInt(j['position']),
        points: asDouble0(j['points']),
        cumulativePoints: asDouble0(j['cumulative_points']),
      );
}

class ComparedDriver {
  const ComparedDriver({required this.driver, required this.driverName, required this.team, required this.summary, required this.rounds});
  final String driver;
  final String driverName;
  final String team;
  final CompareSummary summary;
  final List<ComparedRound> rounds;

  factory ComparedDriver.fromJson(Json j) => ComparedDriver(
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        team: j['team'] as String? ?? '',
        summary: CompareSummary.fromJson(j['summary'] as Json),
        rounds: asList(j['rounds']).map(ComparedRound.fromJson).toList(),
      );
}

class Comparison {
  const Comparison({required this.season, required this.drivers, this.racesCompared, this.headToHead = const {}});
  final int season;
  final List<ComparedDriver> drivers;
  final int? racesCompared; // only when exactly 2 drivers
  final Map<String, int> headToHead; // driver code -> races finished ahead

  factory Comparison.fromJson(Json j) {
    final h = j['head_to_head'] as Json?;
    return Comparison(
      season: asInt(j['season'])!,
      drivers: asList(j['drivers']).map(ComparedDriver.fromJson).toList(),
      racesCompared: asInt(h?['races_compared']),
      headToHead: {
        if (h != null)
          for (final e in h.entries)
            if (e.key != 'races_compared') e.key: asInt(e.value) ?? 0,
      },
    );
  }
}
