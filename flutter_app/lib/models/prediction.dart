// Predictions (GET /predict/{season}/{round}, POST /predict/upcoming,
// GET /predict/qualifying/..., GET /model/info, GET /predictions/history/{season}).
import 'json.dart';

/// Anything with a driver code, name and team (race and qualifying predictions),
/// so the same probability bar can show both.
abstract interface class DriverLike {
  String get driver;
  String get driverName;
  String get team;
}

/// What the shared prediction page needs from a race or qualifying prediction.
abstract interface class PredictionHeader {
  int get season;
  String get event;
  bool get unseenSeason;
}

/// The pre-race values the model used (before imputation; null = no history yet).
class PredictionInputs {
  const PredictionInputs({
    this.gridPosition,
    this.qualifyingPosition,
    this.driverPointsBefore,
    this.constructorPointsBefore,
    this.previousFinish,
    this.recentAvgFinish,
  });
  final int? gridPosition;
  final int? qualifyingPosition;
  final double? driverPointsBefore;
  final double? constructorPointsBefore;
  final int? previousFinish;
  final double? recentAvgFinish;

  factory PredictionInputs.fromJson(Json? j) => j == null
      ? const PredictionInputs()
      : PredictionInputs(
          gridPosition: asInt(j['grid_position']),
          qualifyingPosition: asInt(j['qualifying_position']),
          driverPointsBefore: asDouble(j['driver_points_before']),
          constructorPointsBefore: asDouble(j['constructor_points_before']),
          previousFinish: asInt(j['previous_finish']),
          recentAvgFinish: asDouble(j['recent_avg_finish']),
        );
}

class PredictedDriver implements DriverLike {
  const PredictedDriver({
    required this.rank,
    required this.driver,
    required this.driverName,
    required this.team,
    required this.gridPosition,
    required this.qualifyingPosition,
    required this.winnerChance,
    required this.podiumChance,
    required this.inputs,
  });
  final int rank;
  @override
  final String driver;
  @override
  final String driverName;
  @override
  final String team;
  final int? gridPosition;
  final int? qualifyingPosition;
  final double winnerChance; // 0–1, sums to 1 within a race
  final double podiumChance; // 0–1 each
  final PredictionInputs inputs;

  factory PredictedDriver.fromJson(Json j) => PredictedDriver(
        rank: asInt(j['rank'])!,
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        team: j['team'] as String,
        gridPosition: asInt(j['grid_position']),
        qualifyingPosition: asInt(j['qualifying_position']),
        winnerChance: asDouble0(j['winner_chance']),
        podiumChance: asDouble0(j['podium_chance']),
        inputs: PredictionInputs.fromJson(j['inputs'] as Json?),
      );
}

class RacePrediction implements PredictionHeader {
  const RacePrediction({
    required this.season,
    required this.round,
    required this.event,
    required this.drivers,
    this.savedId,
    this.unseenSeason = false,
  });
  @override
  final int season;
  final int round;
  @override
  final String event;
  final List<PredictedDriver> drivers; // ranked by winner chance
  final int? savedId; // only for saved upcoming predictions
  @override
  final bool unseenSeason; // true = the models never saw this season in training (e.g. 2026)

  /// Drivers ordered by podium chance (the "most likely podium" is the first 3).
  List<PredictedDriver> get byPodiumChance =>
      [...drivers]..sort((a, b) => b.podiumChance.compareTo(a.podiumChance));

  factory RacePrediction.fromJson(Json j) => RacePrediction(
        season: asInt(j['season'])!,
        round: asInt(j['round'])!,
        event: j['event'] as String,
        drivers: asList(j['drivers']).map(PredictedDriver.fromJson).toList(),
        savedId: asInt((j['saved_prediction'] as Json?)?['id']),
        unseenSeason: j['unseen_season'] as bool? ?? false,
      );
}

/// One driver in a POST /predict/upcoming request.
class UpcomingEntry {
  const UpcomingEntry({
    required this.driver,
    required this.driverName,
    required this.team,
    required this.qualifyingPosition,
    this.gridPosition,
  });
  final String driver;
  final String driverName;
  final String team;
  final int qualifyingPosition;
  final int? gridPosition;

  Json toJson() => {
        'driver': driver,
        'driver_name': driverName,
        'team': team,
        'qualifying_position': qualifyingPosition,
        if (gridPosition != null) 'grid_position': gridPosition,
      };
}

// ---------- Qualifying prediction (before qualifying) ----------

/// The pre-qualifying values the qualifying models used (null = no history yet).
class QualifyingInputs {
  const QualifyingInputs({
    this.previousQuali,
    this.recentAvgQuali,
    this.circuitAvgQuali,
    this.driverPointsBefore,
    this.constructorPointsBefore,
    this.previousFinish,
    this.recentAvgFinish,
  });
  final int? previousQuali;
  final double? recentAvgQuali;
  final double? circuitAvgQuali; // same circuit, earlier seasons
  final double? driverPointsBefore;
  final double? constructorPointsBefore;
  final int? previousFinish;
  final double? recentAvgFinish;

  factory QualifyingInputs.fromJson(Json? j) => j == null
      ? const QualifyingInputs()
      : QualifyingInputs(
          previousQuali: asInt(j['previous_quali']),
          recentAvgQuali: asDouble(j['recent_avg_quali']),
          circuitAvgQuali: asDouble(j['circuit_avg_quali']),
          driverPointsBefore: asDouble(j['driver_points_before']),
          constructorPointsBefore: asDouble(j['constructor_points_before']),
          previousFinish: asInt(j['previous_finish']),
          recentAvgFinish: asDouble(j['recent_avg_finish']),
        );
}

class QualifyingDriver implements DriverLike {
  const QualifyingDriver({
    required this.rank,
    required this.driver,
    required this.driverName,
    required this.team,
    required this.poleChance,
    required this.top10Chance,
    required this.inputs,
    this.actualQualifyingPosition,
  });
  final int rank;
  @override
  final String driver;
  @override
  final String driverName;
  @override
  final String team;
  final double poleChance; // 0–1, sums to 1 within a race
  final double top10Chance; // 0–1 each
  final int? actualQualifyingPosition; // null before qualifying
  final QualifyingInputs inputs;

  factory QualifyingDriver.fromJson(Json j) => QualifyingDriver(
        rank: asInt(j['rank'])!,
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        team: j['team'] as String,
        poleChance: asDouble0(j['pole_chance']),
        top10Chance: asDouble0(j['top10_chance']),
        actualQualifyingPosition: asInt(j['actual_qualifying_position']),
        inputs: QualifyingInputs.fromJson(j['inputs'] as Json?),
      );
}

class QualifyingPrediction implements PredictionHeader {
  const QualifyingPrediction({
    required this.season,
    required this.round,
    required this.event,
    required this.drivers,
    this.unseenSeason = false,
  });
  @override
  final int season;
  final int round;
  @override
  final String event;
  final List<QualifyingDriver> drivers; // ranked by pole chance
  @override
  final bool unseenSeason;

  /// Drivers ordered by top-10 chance (the predicted top 10 is the first 10).
  List<QualifyingDriver> get byTop10Chance =>
      [...drivers]..sort((a, b) => b.top10Chance.compareTo(a.top10Chance));

  /// True when the real qualifying results are known (past races).
  bool get hasResult => drivers.any((d) => d.actualQualifyingPosition != null);

  factory QualifyingPrediction.fromJson(Json j) => QualifyingPrediction(
        season: asInt(j['season'])!,
        round: asInt(j['round'])!,
        event: j['event'] as String,
        drivers: asList(j['drivers']).map(QualifyingDriver.fromJson).toList(),
        unseenSeason: j['unseen_season'] as bool? ?? false,
      );
}

/// One driver in a POST /predict/qualifying/upcoming request (line-up only).
class LineupEntry {
  const LineupEntry({required this.driver, required this.driverName, required this.team});
  final String driver;
  final String driverName;
  final String team;

  Json toJson() => {'driver': driver, 'driver_name': driverName, 'team': team};
}

class TestResult {
  const TestResult({required this.model, required this.metric, required this.correct, required this.rate, this.rocAuc});
  final String model;
  final String metric;
  final String correct; // e.g. "13 / 24"
  final double rate;
  final double? rocAuc;

  bool get isBaseline => model.toLowerCase().contains('baseline');

  factory TestResult.fromJson(Json j) => TestResult(
        model: j['model'] as String,
        metric: j['metric'] as String,
        correct: j['correct'] as String,
        rate: asDouble0(j['rate']),
        rocAuc: asDouble(j['roc_auc']),
      );
}

class ModelInfo {
  const ModelInfo({
    required this.winnerModel,
    required this.podiumModel,
    required this.trainedSeasons,
    required this.importance,
    required this.test,
    required this.testNote,
    required this.disclaimer,
    this.qualifying,
  });
  final String winnerModel;
  final String podiumModel;
  final List<int> trainedSeasons;
  final Map<String, List<String>> importance; // 'winner' / 'podium' -> features, most important first
  final Map<String, List<TestResult>> test; // 'winner' / 'podium'
  final String testNote;
  final String disclaimer;
  final QualifyingModelInfo? qualifying;

  factory ModelInfo.fromJson(Json j) => ModelInfo(
        winnerModel: j['winner_model'] as String,
        podiumModel: j['podium_model'] as String,
        trainedSeasons: (j['trained_seasons'] as List).map((e) => asInt(e)!).toList(),
        importance: (j['feature_importance_order'] as Json)
            .map((k, v) => MapEntry(k, (v as List).cast<String>())),
        test: (j['test_2025'] as Json)
            .map((k, v) => MapEntry(k, asList(v).map(TestResult.fromJson).toList())),
        testNote: j['test_note'] as String? ?? '',
        disclaimer: j['disclaimer'] as String? ?? '',
        qualifying: j['qualifying'] == null ? null : QualifyingModelInfo.fromJson(j['qualifying'] as Json),
      );
}

Map<String, List<TestResult>> _tests(Object? j) => j == null
    ? const {}
    : (j as Json).map((k, v) => MapEntry(k, asList(v).map(TestResult.fromJson).toList()));

/// GET /model/info -> "qualifying": the pole and top-10 models.
class QualifyingModelInfo {
  const QualifyingModelInfo({
    required this.poleModel,
    required this.top10Model,
    required this.importance,
    required this.test2025,
    required this.test2026,
    required this.testNote,
  });
  final String poleModel;
  final String top10Model;
  final Map<String, List<String>> importance; // 'pole' / 'top10'
  final Map<String, List<TestResult>> test2025; // 'pole' / 'top10'
  final Map<String, List<TestResult>> test2026; // unseen season
  final String testNote;

  factory QualifyingModelInfo.fromJson(Json j) => QualifyingModelInfo(
        poleModel: j['pole_model'] as String,
        top10Model: j['top10_model'] as String,
        importance: (j['feature_importance_order'] as Json? ?? const {})
            .map((k, v) => MapEntry(k, (v as List).cast<String>())),
        test2025: _tests(j['test_2025']),
        test2026: _tests(j['test_2026_unseen']),
        testNote: j['test_note'] as String? ?? '',
      );
}

/// Plain-language names for the model features.
const featureLabels = <String, String>{
  'grid_position': 'Grid position',
  'qualifying_position': 'Qualifying position',
  'driver_points_before': 'Driver points before the race',
  'constructor_points_before': 'Team points before the race',
  'previous_finish': 'Previous race finish',
  'recent_avg_finish': 'Average finish (last 3 races)',
  'no_previous_finish': 'No previous race this season',
  'no_recent_history': 'No recent races this season',
  'previous_quali': 'Previous qualifying position',
  'recent_avg_quali': 'Average qualifying (last 3 races)',
  'circuit_avg_quali': 'Average qualifying at this circuit (earlier seasons)',
  'no_circuit_history': 'No earlier races at this circuit',
};

class HistoryRace {
  const HistoryRace({
    required this.round,
    required this.event,
    required this.predictedAt,
    required this.timesPredicted,
    required this.winnerDriver,
    required this.winnerName,
    required this.winnerChance,
    required this.podium,
    this.actualWinner,
    this.actualPodium = const [],
    this.winnerCorrect,
    this.podiumHits,
    this.source = 'before_race',
    this.unseenSeason = false,
  });
  final int round;
  final String event;
  final DateTime? predictedAt;
  final int timesPredicted;
  final String winnerDriver;
  final String winnerName;
  final double winnerChance;
  final List<String> podium; // predicted podium driver codes
  final String? actualWinner; // null if no result yet
  final List<String> actualPodium;
  final bool? winnerCorrect;
  final int? podiumHits;
  final String source; // 'before_race' (saved when qualifying was sent) or 'backfilled' (generated later from pre-race data)
  final bool unseenSeason; // season not used to train the models

  bool get hasResult => winnerCorrect != null;
  bool get backfilled => source == 'backfilled';

  factory HistoryRace.fromJson(Json j) {
    final w = j['predicted_winner'] as Json;
    final r = j['result'] as Json?;
    return HistoryRace(
      round: asInt(j['round'])!,
      event: j['event'] as String,
      predictedAt: DateTime.tryParse(j['predicted_at'] as String? ?? '')?.toLocal(),
      timesPredicted: asInt(j['times_predicted']) ?? 1,
      winnerDriver: w['driver'] as String,
      winnerName: w['driver_name'] as String,
      winnerChance: asDouble0(w['winner_chance']),
      podium: asList(j['predicted_podium']).map((e) => e['driver'] as String).toList(),
      actualWinner: r?['actual_winner'] as String?,
      actualPodium: (r?['actual_podium'] as List? ?? const []).cast<String>(),
      winnerCorrect: r?['winner_correct'] as bool?,
      podiumHits: asInt(r?['podium_hits']),
      source: j['source'] as String? ?? 'before_race',
      unseenSeason: j['unseen_season'] as bool? ?? false,
    );
  }
}

class PredictionHistory {
  const PredictionHistory({required this.season, required this.races, required this.summary, required this.note, this.unseenSeason = false});
  final int season;
  final bool unseenSeason;
  final List<HistoryRace> races;
  final Map<String, int> summary;
  final String note;

  factory PredictionHistory.fromJson(Json j) => PredictionHistory(
        season: asInt(j['season'])!,
        races: asList(j['races']).map(HistoryRace.fromJson).toList(),
        summary: (j['summary'] as Json).map((k, v) => MapEntry(k, asInt(v) ?? 0)),
        note: j['note'] as String? ?? '',
        unseenSeason: j['unseen_season'] as bool? ?? false,
      );
}
