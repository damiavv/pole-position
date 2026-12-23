// Plain-language explanations for the "?" help (design/DESIGN.md v2, section 7).
class Glossary {
  Glossary._();

  static const terms = <String, String>{
    'Grand Prix': 'One race weekend, ending with the main race on Sunday.',
    'Qualifying': 'A timed session that decides the starting order for the race.',
    'Pole position': 'Starting first on the grid, earned by the fastest qualifying lap.',
    'Grid': 'The starting order of the cars.',
    'Podium': 'Finishing in the top 3.',
    'Constructor': 'A team, which builds the car and runs two drivers.',
    'DNF': '"Did not finish": the driver retired from the race.',
    'DNS': '"Did not start": the driver did not take part in the race.',
    'Points': 'Awarded to the top 10 finishers; they decide the championships.',
    'Win chance': "Our model's estimate of how likely a driver is to win, based on past races.",
    'Podium chance': "Our model's estimate of how likely a driver is to finish in the top 3.",
    'Places gained': 'How many places a driver moved up from their starting position to the finish.',
    'Average finish': "A driver's average finishing position over the season (lower is better).",
  };

  static String explain(String term) => terms[term] ?? '';
}
