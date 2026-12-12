# Audit pass — what was and was not verified

Changed (source-level, NOT compiled or run — no Flutter/Dart SDK was available):
- `/health` no longer returns the room code or lock state.
- Unauthenticated sockets: tracked, capped at 16, dropped after 10 s, closed after 5 failed joins, and closed on `close()`.
- Removed private `firstOrNull` extensions (Dart 3 core provides it).
- Gradle wrapper pinned to 8.12 with the official wrapper JAR/scripts (v8.12.0 tag).
- Added `test/networking/lan_server_hardening_test.dart` (loopback WebSocket tests).

Known remaining items: release build is signed with the debug key; manual join (room code, no invite token) is allowed by design; the 8 KB message cap is checked after the frame is received; UI redesign, localization audit, history storage audit, widget tests and refactor to the full target tree were not done.
