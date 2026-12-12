# DALEEL architecture

## Dependency direction

`presentation → domain ← data` is the intended feature boundary. Game rules and entities are Dart-only. Room networking adapts socket messages to commands and feeds role-filtered snapshots to the Provider layer.

## Feature-first modules

- `game/domain`: immutable players, cards, clues, match state, enums, and authoritative `GameEngine`.
- `game/data`: validated asset-backed word repository.
- `game/presentation`: board, clue input, scoreboard, result, and screens.
- `rooms/domain`: room invitation and repository contract.
- `rooms/data`: host-side Dart `HttpServer`, WebSocket client, and protocol implementation.
- `rooms/presentation`: Provider state, room creation/joining, QR flow, and lobby.
- `settings` and `history`: local user settings and match history.

## Authority and lifecycle

Only the host's `LanRoomServer` owns the `GameEngine`. Guests send intents and receive authoritative snapshots. The host is also the single point of failure; no cloud coordinator, durable snapshot, or secure host migration exists. Intentional host exit notifies guests before closure. Unexpected host socket loss receives a 20-second reconnect grace period, followed by explicit room closure. Guest intentional departure removes the session and broadcasts `player_left`.

## Public/private state

`GameState.toWire(revealSecrets: false)` serializes unrevealed cards without their `color`. A Spymaster receives `revealSecrets: true`; revealed card colors are public. Session tokens are not included in room/player snapshots.

## Dependency injection

Collaborators are passed through constructors; no service locator is used. `RoomProvider` owns the repository subscription and disposes it with the repository. Provider remains the existing state-management approach.

## Timer and audio modules

- `GameState` carries the selected turn duration and authoritative epoch deadline. `GameEngine` creates and advances deadlines as part of pure game-state transitions.
- `LanRoomServer` is responsible for scheduling timeout transitions and checking expiration before accepting a new action. `RoomProvider` estimates server/client clock offset from each snapshot; the UI only renders the countdown.
- `AudioManager` centralizes music/effect playback and is intentionally independent from the game engine and network layer. The SettingsProvider persists per-device audio preferences.
