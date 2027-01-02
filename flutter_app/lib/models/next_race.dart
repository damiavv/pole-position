// The next race of the calendar with its prediction (GET /upcoming).
// Before qualifying: pole / top-10 chances. After qualifying: also the saved winner / podium prediction.
import 'json.dart';
import 'prediction.dart';
import 'race.dart';

class NextRace {
  const NextRace({
    required this.race,
    required this.startTime,
    required this.qualifying,
    this.prediction,
    this.predictedAt,
  });
  final Race race;
  final DateTime startTime; // UTC
  final QualifyingPrediction qualifying;
  final RacePrediction? prediction; // null before qualifying
  final DateTime? predictedAt;

  bool get afterQualifying => prediction != null;
  bool started(DateTime now) => !now.isBefore(startTime);

  /// Finished weekend stages for the timeline: practice is over by the last day before the race.
  int stagesDone(DateTime now) =>
      afterQualifying ? 2 : (startTime.difference(now) <= const Duration(hours: 25) ? 1 : 0);

  /// "IN 12 DAYS", "TOMORROW", "TODAY" (calendar days on this phone) or "RACE STARTED".
  String countdown(DateTime now) {
    if (started(now)) return 'RACE STARTED';
    DateTime day(DateTime t) => DateTime.utc(t.toLocal().year, t.toLocal().month, t.toLocal().day);
    final days = day(startTime).difference(day(now)).inDays;
    return switch (days) { 0 => 'TODAY', 1 => 'TOMORROW', _ => 'IN $days DAYS' };
  }

  /// Changes when there is something new to show.
  String get version => '${race.season}-${race.round}-$startTime-$predictedAt';

  /// Null when the calendar has no next race (e.g. between two seasons).
  static NextRace? fromJson(Json j) {
    final r = j['race'] as Json?;
    if (r == null) return null;
    final season = asInt(r['season'])!;
    final race = Race.fromJson(season, r);
    final saved = j['race_prediction'] as Json?;
    return NextRace(
      race: race,
      startTime: DateTime.parse(r['start_time'] as String),
      qualifying: QualifyingPrediction(
        season: season,
        round: race.round,
        event: race.event,
        drivers: asList(j['qualifying_prediction']).map(QualifyingDriver.fromJson).toList(),
        unseenSeason: true,
      ),
      prediction: saved == null
          ? null
          : RacePrediction(
              season: season,
              round: race.round,
              event: race.event,
              drivers: asList(saved['drivers']).map(PredictedDriver.fromJson).toList(),
              unseenSeason: true,
            ),
      predictedAt: saved == null ? null : DateTime.parse(saved['predicted_at'] as String),
    );
  }
}
