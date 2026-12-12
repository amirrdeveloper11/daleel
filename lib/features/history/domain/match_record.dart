class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.date,
    required this.language,
    required this.players,
    required this.winner,
    required this.turns,
  });

  final String id;
  final DateTime date;
  final String language;
  final int players;
  final String winner;
  final int turns;

  Map<String, Object?> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'language': language,
    'players': players,
    'winner': winner,
    'turns': turns,
  };

  factory MatchRecord.fromJson(Map<String, dynamic> json) => MatchRecord(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    language: json['language'] as String? ?? 'en',
    players: (json['players'] as num?)?.toInt() ?? 0,
    winner: json['winner'] as String? ?? 'unknown',
    turns: (json['turns'] as num?)?.toInt() ?? 0,
  );
}
