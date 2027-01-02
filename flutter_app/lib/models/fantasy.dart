// Fantasy Mode (Feature 2): GET /fantasy/rules, GET /fantasy/{season},
// GET /fantasy/{season}/{round}, PUT /fantasy/{season}/{round}/team.
import 'json.dart';
import 'prediction.dart' show DriverLike;

class FantasyRules {
  const FantasyRules({
    required this.budget,
    required this.teamDrivers,
    required this.minPrice,
    required this.maxPrice,
    required this.finishPoints,
    this.teamRule = '',
    required this.priceRule,
    required this.scoringRule,
    required this.lockRule,
    required this.predictionRule,
    required this.seasons,
  });
  final double budget;
  final int teamDrivers;
  final double minPrice;
  final double maxPrice;
  final Map<int, int> finishPoints; // finishing position -> points
  final String teamRule; // one team through the season, free changes
  final String priceRule;
  final String scoringRule;
  final String lockRule;
  final String predictionRule;
  final List<int> seasons; // seasons playable in Fantasy Mode

  factory FantasyRules.fromJson(Json j) => FantasyRules(
    budget: asDouble0(j['budget']),
    teamDrivers: asInt(j['team_drivers']) ?? 5,
    minPrice: asDouble0(j['min_price']),
    maxPrice: asDouble0(j['max_price']),
    finishPoints: (j['finish_points'] as Json).map((k, v) => MapEntry(int.parse(k), asInt(v)!)),
    teamRule: j['team_rule'] as String? ?? '',
    priceRule: j['price_rule'] as String,
    scoringRule: j['scoring_rule'] as String,
    lockRule: j['lock_rule'] as String,
    predictionRule: j['prediction_rule'] as String,
    seasons: (j['seasons'] as List).map((e) => asInt(e)!).toList(),
  );
}

class FantasyDriver implements DriverLike {
  const FantasyDriver({
    required this.driver,
    required this.driverName,
    required this.team,
    required this.price,
    required this.pointsBefore,
    required this.predictedPlace,
    required this.predictedPoints,
    required this.reason,
  });
  @override
  final String driver;
  @override
  final String driverName;
  @override
  final String team;
  final double price; // $M
  final double pointsBefore;
  final int predictedPlace;
  final int predictedPoints;
  final String reason;

  factory FantasyDriver.fromJson(Json j) => FantasyDriver(
    driver: j['driver'] as String,
    driverName: j['driver_name'] as String,
    team: j['team'] as String,
    price: asDouble0(j['price']),
    pointsBefore: asDouble0(j['points_before']),
    predictedPlace: asInt(j['predicted_place'])!,
    predictedPoints: asInt(j['predicted_points'])!,
    reason: j['reason'] as String? ?? '',
  );
}

class FantasyConstructor {
  const FantasyConstructor({
    required this.team,
    required this.price,
    required this.pointsBefore,
    required this.drivers,
    required this.predictedPoints,
  });
  final String team;
  final double price;
  final double pointsBefore;
  final List<String> drivers;
  final int predictedPoints;

  factory FantasyConstructor.fromJson(Json j) => FantasyConstructor(
    team: j['team'] as String,
    price: asDouble0(j['price']),
    pointsBefore: asDouble0(j['points_before']),
    drivers: (j['drivers'] as List).cast<String>(),
    predictedPoints: asInt(j['predicted_points'])!,
  );
}

class SuggestedTeam {
  const SuggestedTeam({
    required this.drivers,
    required this.constructor,
    required this.cost,
    required this.predictedPoints,
  });
  final List<String> drivers;
  final String constructor;
  final double cost;
  final int predictedPoints;

  static SuggestedTeam? fromJson(Json? j) => j == null
      ? null
      : SuggestedTeam(
          drivers: (j['drivers'] as List).cast<String>(),
          constructor: j['constructor'] as String,
          cost: asDouble0(j['cost']),
          predictedPoints: asInt(j['predicted_points'])!,
        );
}

class FantasyTeam {
  const FantasyTeam({
    required this.drivers,
    required this.constructor,
    required this.budgetUsed,
    required this.predictedPoints,
    required this.mode,
    required this.locked,
  });
  final List<String> drivers;
  final String constructor;
  final double budgetUsed;
  final int predictedPoints;
  final String mode;
  final bool locked;

  static FantasyTeam? fromJson(Json? j) => j == null
      ? null
      : FantasyTeam(
          drivers: (j['drivers'] as List).cast<String>(),
          constructor: j['constructor'] as String,
          budgetUsed: asDouble0(j['budget_used']),
          predictedPoints: asInt(j['predicted_points']) ?? 0,
          mode: j['mode'] as String,
          locked: j['locked'] as bool? ?? false,
        );
}

/// The team a race starts with: the picks of the closest earlier saved race. Nothing is saved yet,
/// and it can be over the budget because prices change from race to race.
class CarriedTeam {
  const CarriedTeam({
    required this.fromRound,
    required this.drivers,
    required this.constructor,
    required this.notRacing,
  });
  final int fromRound;
  final List<String> drivers; // without drivers who are not in this race
  final String? constructor;
  final List<String> notRacing;

  static CarriedTeam? fromJson(Json? j) => j == null
      ? null
      : CarriedTeam(
          fromRound: asInt(j['from_round'])!,
          drivers: (j['drivers'] as List).cast<String>(),
          constructor: j['constructor'] as String?,
          notRacing: (j['not_racing'] as List? ?? const []).cast<String>(),
        );
}

/// The user's latest saved team in a season (shown on the Fantasy tab).
class CurrentTeam {
  const CurrentTeam({required this.round, required this.drivers, required this.constructor});
  final int round;
  final List<String> drivers;
  final String constructor;

  static CurrentTeam? fromJson(Json? j) => j == null
      ? null
      : CurrentTeam(
          round: asInt(j['round'])!,
          drivers: (j['drivers'] as List).cast<String>(),
          constructor: j['constructor'] as String,
        );
}

class DriverScore {
  const DriverScore({
    required this.driver,
    required this.finish,
    required this.grid,
    required this.finishPoints,
    required this.placesGained,
    required this.points,
  });
  final String driver;
  final int? finish; // null = did not start
  final int? grid; // 0 = pit lane
  final int finishPoints;
  final int placesGained;
  final int points;

  factory DriverScore.fromJson(Json j) => DriverScore(
    driver: j['driver'] as String,
    finish: asInt(j['finish']),
    grid: asInt(j['grid']),
    finishPoints: asInt(j['finish_points']) ?? 0,
    placesGained: asInt(j['places_gained']) ?? 0,
    points: asInt(j['points']) ?? 0,
  );
}

class FantasyResult {
  const FantasyResult({
    required this.totalPoints,
    required this.driverPoints,
    required this.constructorPoints,
    required this.suggestedPoints,
    required this.drivers,
    this.suggestedTeam,
  });
  final int totalPoints;
  final int driverPoints;
  final int constructorPoints;
  final int suggestedPoints; // what the suggested team really scored
  final List<DriverScore> drivers;
  final SuggestedTeam? suggestedTeam;

  static FantasyResult? fromJson(Json? j) => j == null
      ? null
      : FantasyResult(
          totalPoints: asInt(j['total_points'])!,
          driverPoints: asInt(j['driver_points'])!,
          constructorPoints: asInt(j['constructor_points'])!,
          suggestedPoints: asInt(j['suggested_points'])!,
          drivers: asList(j['drivers']).map(DriverScore.fromJson).toList(),
          suggestedTeam: SuggestedTeam.fromJson(j['suggested_team'] as Json?),
        );
}

/// One race in Fantasy Mode: the market (prices and predictions) plus the user's team.
class FantasyRace {
  const FantasyRace({
    required this.season,
    required this.round,
    required this.event,
    required this.mode,
    required this.predictionStage,
    required this.budget,
    required this.drivers,
    required this.constructors,
    required this.open,
    required this.status,
    this.suggested,
    this.startTime,
    this.team,
    this.carried,
    this.result,
  });
  final int season;
  final int round;
  final String event;
  final String mode; // "replay" (race already happened) or "live" (before the race)
  final String predictionStage; // "after_qualifying" or "before_qualifying"
  final double budget;
  final List<FantasyDriver> drivers; // in predicted order
  final List<FantasyConstructor> constructors;
  final bool open; // new picks allowed
  final String status; // open, saved, locked, scored, missed
  final SuggestedTeam? suggested;
  final DateTime? startTime;
  final FantasyTeam? team;
  final CarriedTeam? carried; // starting team from an earlier race (only while there is no saved team)
  final FantasyResult? result;

  bool get isReplay => mode == 'replay';
  bool get canEdit => team == null ? open : !team!.locked;

  FantasyDriver? driverByCode(String code) {
    for (final d in drivers) {
      if (d.driver == code) return d;
    }
    return null;
  }

  FantasyConstructor? constructorByName(String team) {
    for (final c in constructors) {
      if (c.team == team) return c;
    }
    return null;
  }

  factory FantasyRace.fromJson(Json j) => FantasyRace(
    season: asInt(j['season'])!,
    round: asInt(j['round'])!,
    event: j['event'] as String,
    mode: j['mode'] as String,
    predictionStage: j['prediction_stage'] as String? ?? 'after_qualifying',
    budget: asDouble0(j['budget']),
    drivers: asList(j['drivers']).map(FantasyDriver.fromJson).toList(),
    constructors: asList(j['constructors']).map(FantasyConstructor.fromJson).toList(),
    open: j['open'] as bool? ?? false,
    status: j['status'] as String? ?? 'open',
    suggested: SuggestedTeam.fromJson(j['suggested_team'] as Json?),
    startTime: j['start_time'] == null ? null : DateTime.parse(j['start_time'] as String),
    team: FantasyTeam.fromJson(j['team'] as Json?),
    carried: CarriedTeam.fromJson(j['carried_team'] as Json?),
    result: FantasyResult.fromJson(j['result'] as Json?),
  );
}

class FantasySeasonRace {
  const FantasySeasonRace({
    required this.round,
    required this.event,
    required this.mode,
    required this.status,
    this.startTime,
    this.points,
    this.suggestedPoints,
  });
  final int round;
  final String event;
  final String mode;
  final String status;
  final DateTime? startTime;
  final int? points;
  final int? suggestedPoints;

  factory FantasySeasonRace.fromJson(Json j) => FantasySeasonRace(
    round: asInt(j['round'])!,
    event: j['event'] as String,
    mode: j['mode'] as String,
    status: j['status'] as String,
    startTime: j['start_time'] == null ? null : DateTime.parse(j['start_time'] as String),
    points: asInt(j['points']),
    suggestedPoints: asInt(j['suggested_points']),
  );
}

class FantasySeason {
  const FantasySeason({
    required this.season,
    required this.races,
    required this.racesScored,
    required this.totalPoints,
    required this.suggestedTotalPoints,
    this.currentTeam,
    this.nextRound,
  });
  final int season;
  final List<FantasySeasonRace> races;
  final int racesScored;
  final int totalPoints;
  final int suggestedTotalPoints;
  final CurrentTeam? currentTeam; // null = no team saved yet
  final int? nextRound; // next race to play (null = none open)

  factory FantasySeason.fromJson(Json j) {
    final s = j['summary'] as Json;
    return FantasySeason(
      season: asInt(j['season'])!,
      races: asList(j['races']).map(FantasySeasonRace.fromJson).toList(),
      racesScored: asInt(s['races_scored']) ?? 0,
      totalPoints: asInt(s['total_points']) ?? 0,
      suggestedTotalPoints: asInt(s['suggested_total_points']) ?? 0,
      currentTeam: CurrentTeam.fromJson(j['current_team'] as Json?),
      nextRound: asInt(j['next_round']),
    );
  }
}

/// "$12.5M"
String money(double v) => '\$${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}M';
