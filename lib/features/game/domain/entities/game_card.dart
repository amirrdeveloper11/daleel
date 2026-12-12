import '../enums/game_enums.dart';

class GameCard {
  const GameCard({
    required this.id,
    required this.word,
    required this.color,
    this.isRevealed = false,
  });

  final String id;
  final String word;
  final CardColor color;
  final bool isRevealed;

  GameCard copyWith({bool? isRevealed}) => GameCard(
    id: id,
    word: word,
    color: color,
    isRevealed: isRevealed ?? this.isRevealed,
  );

  Map<String, Object?> toWire({required bool revealSecret}) => {
    'id': id,
    'word': word,
    'revealed': isRevealed,
    if (revealSecret || isRevealed) 'color': color.wireValue,
  };
}
