import '../entities/game_state.dart';
import '../services/game_engine.dart';

class SubmitClueUseCase {
  const SubmitClueUseCase(this._engine);
  final GameEngine _engine;

  GameState call({
    required GameState state,
    required String playerId,
    required String clue,
    required int number,
  }) => _engine.submitClue(
    state: state,
    playerId: playerId,
    clue: clue,
    number: number,
  );
}
