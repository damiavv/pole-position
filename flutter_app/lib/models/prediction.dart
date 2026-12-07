// Predictions (GET /predict/{season}/{round}, POST /predict/upcoming,
// GET /model/info, GET /predictions/history/{season}).
import 'json.dart';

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

class PredictedDriver {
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
  final String driver;
  final String driverName;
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

class RacePrediction {
  const RacePrediction({
    required this.season,
    required this.round,
    required this.event,
    required this.drivers,
    this.savedId,
    this.unseenSeason = false,
  });
  final int season;
  final int round;
  final String event;
  final List<PredictedDriver> drivers; // ranked by winner chance
  final int? savedId; // only for saved upcoming predictions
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
  });
  final String winnerModel;
  final String podiumModel;
  final List<int> trainedSeasons;
  final Map<String, List<String>> importance; // 'winner' / 'podium' -> features, most important first
  final Map<String, List<TestResult>> test; // 'winner' / 'podium'
  final String testNote;
  final String disclaimer;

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
