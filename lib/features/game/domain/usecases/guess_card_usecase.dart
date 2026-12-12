import '../entities/game_state.dart';
import '../services/game_engine.dart';

class GuessCardUseCase {
  const GuessCardUseCase(this._engine);
  final GameEngine _engine;

  GameState call({
    required GameState state,
    required String playerId,
    required String cardId,
  }) => _engine.guessCard(state: state, playerId: playerId, cardId: cardId);
}
