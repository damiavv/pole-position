// Races and race results (GET /seasons/{season}/races, GET /results/{season}/{round}).
import 'circuits.dart';
import 'json.dart';

class Race {
  const Race({required this.season, required this.round, required this.event});
  final int season;
  final int round;
  final String event;

  factory Race.fromJson(int season, Json j) =>
      Race(season: season, round: asInt(j['round'])!, event: j['event'] as String);

  /// "Japanese Grand Prix" -> "JAPANESE GP"
  String get shortName => shortEventName(event);

  /// Two-letter country code for the flag (the dataset has no country column).
  String? get countryCode => eventCountry[event];

  /// Circuit with its track outline; null for an event that is not in the list.
  Circuit? get circuit => circuitFor(season, event);
}

String shortEventName(String event) =>
    event.replaceAll('Grand Prix', 'GP').toUpperCase();

/// Event name -> ISO country code. Covers every event in the 2021–2026 data.
const eventCountry = <String, String>{
  'Abu Dhabi Grand Prix': 'AE',
  'Barcelona Grand Prix': 'ES', // new name in 2026
  'Australian Grand Prix': 'AU',
  'Austrian Grand Prix': 'AT',
  'Azerbaijan Grand Prix': 'AZ',
  'Bahrain Grand Prix': 'BH',
  'Belgian Grand Prix': 'BE',
  'British Grand Prix': 'GB',
  'Canadian Grand Prix': 'CA',
  'Chinese Grand Prix': 'CN',
  'Dutch Grand Prix': 'NL',
  'Emilia Romagna Grand Prix': 'IT',
  'French Grand Prix': 'FR',
  'Hungarian Grand Prix': 'HU',
  'Italian Grand Prix': 'IT',
  'Japanese Grand Prix': 'JP',
  'Las Vegas Grand Prix': 'US',
  'Mexico City Grand Prix': 'MX',
  'Miami Grand Prix': 'US',
  'Monaco Grand Prix': 'MC',
  'Portuguese Grand Prix': 'PT',
  'Qatar Grand Prix': 'QA',
  'Russian Grand Prix': 'RU',
  'Saudi Arabian Grand Prix': 'SA',
  'Singapore Grand Prix': 'SG',
  'Spanish Grand Prix': 'ES',
  'Styrian Grand Prix': 'AT',
  'São Paulo Grand Prix': 'BR',
  'Turkish Grand Prix': 'TR',
  'United States Grand Prix': 'US',
};

class ResultRow {
  const ResultRow({
    required this.position,
    required this.driver,
    required this.driverName,
    required this.team,
    required this.gridPosition,
    required this.qualifyingPosition,
    required this.points,
  });
  final int? position; // null = did not start
  final String driver;
  final String driverName;
  final String team;
  final int? gridPosition; // 0 = pit-lane start
  final int? qualifyingPosition;
  final double points;

  factory ResultRow.fromJson(Json j) => ResultRow(
        position: asInt(j['position']),
        driver: j['driver'] as String,
        driverName: j['driver_name'] as String,
        team: j['team'] as String,
        gridPosition: asInt(j['grid_position']),
        qualifyingPosition: asInt(j['qualifying_position']),
        points: asDouble0(j['points']),
      );
}

class RaceResults {
  const RaceResults({required this.season, required this.round, required this.event, required this.results});
  final int season;
  final int round;
  final String event;
  final List<ResultRow> results;

  factory RaceResults.fromJson(Json j) => RaceResults(
        season: asInt(j['season'])!,
        round: asInt(j['round'])!,
        event: j['event'] as String,
        results: asList(j['results']).map(ResultRow.fromJson).toList(),
      );
}
