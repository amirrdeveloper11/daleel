enum Team { red, blue }

enum PlayerRole { spymaster, operative }

enum CardColor { red, blue, neutral, assassin }

enum GameStatus { waiting, playing, redWon, blueWon, redLost, blueLost }

extension TeamX on Team {
  Team get opponent => this == Team.red ? Team.blue : Team.red;
  String get wireValue => name;

  static Team? fromWire(Object? value) => switch (value) {
    'red' => Team.red,
    'blue' => Team.blue,
    _ => null,
  };
}

extension PlayerRoleX on PlayerRole {
  String get wireValue => name;

  static PlayerRole? fromWire(Object? value) => switch (value) {
    'spymaster' => PlayerRole.spymaster,
    'operative' => PlayerRole.operative,
    _ => null,
  };
}

extension CardColorX on CardColor {
  String get wireValue => name;
}
