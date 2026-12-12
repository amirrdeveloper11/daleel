class GameClue {
  const GameClue({
    required this.word,
    required this.number,
    required this.givenBy,
  });

  final String word;
  final int number;
  final String givenBy;

  Map<String, Object?> toJson() => {
    'word': word,
    'number': number,
    'givenBy': givenBy,
  };
}
