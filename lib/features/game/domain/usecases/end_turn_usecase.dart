import '../entities/game_state.dart';
import '../services/game_engine.dart';

class EndTurnUseCase {
  const EndTurnUseCase(this._engine);
  final GameEngine _engine;

  GameState call({required GameState state, required String playerId}) =>
      _engine.endTurn(state: state, playerId: playerId);
}
