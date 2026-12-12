import '../entities/game_player.dart';
import '../entities/game_state.dart';
import '../services/game_engine.dart';

class StartGameUseCase {
  const StartGameUseCase(this._engine);
  final GameEngine _engine;

  GameState call({
    required List<GamePlayer> players,
    required List<String> words,
  }) => _engine.startGame(players: players, words: words);
}
