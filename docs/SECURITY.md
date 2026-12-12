# Security notes

## Controls present in source

- Room codes, player IDs, invitation tokens, and session tokens use `Random.secure()`.
- Each authenticated WebSocket is bound to a server-side player session; action payloads cannot select another player ID.
- Host-only operations are checked against the host session.
- Game actions are validated by the authoritative `GameEngine` for role, team, turn, clue state, card state, and match status.
- Inbound JSON is limited to 8 KiB; unauthenticated sockets have a timeout; pending sockets are capped; authenticated players have a rolling request limit and recent request ID de-duplication.
- Operative snapshots omit colors for unrevealed cards. Spymaster snapshots include the key; revealed card colors become public.
- Room provider no longer writes the unused session token to ordinary SharedPreferences.
- Intentional host/guest departure is processed through explicit protocol events.

## Remaining limitations and risks

- LAN transport uses `ws://` and is not encrypted. A hostile participant on the same network may observe or tamper with traffic.
- Six-character room codes provide limited entropy; manual join uses the code without requiring the QR invitation token. The current failed-join limit is per socket, not a global IP/account quota.
- A malicious host controls the authoritative process and can modify the game state. Client-side code cannot provide protection against a hostile authority.
- The host process is a single point of failure. There is no independent server, durable state store, or secure host migration.
- This is a source-code review, not a penetration test. It does not establish that the app is completely secure.

For public internet multiplayer, deploy an independently operated authoritative backend over WSS/TLS with authentication, authorization, durable room state, global rate limits, and server-side monitoring. Do not expose the current LAN server directly to the internet.

## Timer authority

The turn deadline is created and enforced by the host-side server. Clients only render the countdown. Before handling each action, the server checks whether the deadline has expired and advances the turn first. The timeout transition is therefore not dependent solely on a client-side timer callback. The server remains host-authoritative; a compromised host can still cheat, and LAN `ws://` transport is not encrypted.

## Audio

Audio preferences are non-sensitive per-device settings. No player mute/volume setting is sent over the network or shared with other participants.

## Update (latest audit)

- Failed joins are throttled per remote address (20 per minute) in addition to the per-socket limit; excess upgrades receive HTTP 429.
- Session tokens are compared in constant time.
- Nicknames reject control characters (before whitespace normalisation), markup characters and bidi-override characters; duplicates are rejected case-insensitively.
- Both ends send WebSocket heartbeats (10 s) so dead peers are detected.
- Late gameplay actions are rejected by the engine itself, not only by the server.
- Spymaster key is revealed to all players only after the match ends.
- Still true: `ws://` is unencrypted; the host is trusted; frame size cannot be capped before buffering with `dart:io`.
