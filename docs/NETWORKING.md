# LAN networking protocol

## Topology

The host Flutter process binds Dart `HttpServer` to `InternetAddress.anyIPv4` on the first available port from 4040 through 4045. Guests connect to `ws://<host-ip>:<port>/ws`. `GET /health` provides a lightweight health response. Host IPv4 discovery enumerates non-loopback IPv4 interfaces. All players must be on a mutually reachable LAN/hotspot; AP/client isolation and firewall policy can prevent connections.

## Join and authenticated actions

The first WebSocket message is a JSON `join` object containing room code and nickname; QR invitations additionally carry a random invitation token. Reconnect uses the existing per-player session token. Subsequent actions carry `type`, `requestId`, `sessionToken`, and `payload`. The server binds identity to the authenticated socket, validates the token, limits messages to 8 KiB, enforces 40 messages per rolling minute per player, and de-duplicates recent request IDs.

## Host lifecycle

The host process owns the only server and authoritative `GameEngine`. An intentional host exit sends `room_closed` (`host_left`) to guests before closing the server. If the host socket drops unexpectedly but the process remains alive, the server broadcasts `host_status: connected=false` and starts a 20-second grace period. Reconnecting with the host's existing session token cancels the timer and broadcasts the connected status. If the grace period expires, the server sends `room_closed` (`host_timeout`) and terminates the room.

If the host application/process is killed, no server remains to send a final event. Guests detect the socket failure, attempt reconnect up to five times, and then show a room-unavailable state. This is the strongest honest behavior available without an independent server.

## Guest lifecycle

Intentional guest exit sends `leave_room`. The server marks the guest disconnected, retains the session for up to 24 hours for safe reconnection, broadcasts `player_left`, and sends a fresh room snapshot. An unexpected guest socket loss marks the session disconnected; its session token may reconnect within the session lifetime. Reconnection replaces the old socket for that player rather than creating a duplicate session.

## Host migration and internet connectivity

Host migration is unsupported because game authority and in-memory state exist only in the host process. A trusted migration service, durable snapshots, and authority epochs would be required. The current LAN topology does not provide NAT traversal or an internet relay, so players on unrelated mobile networks cannot reliably connect. `ws://` is unencrypted and must not be exposed to the public internet.

## Authoritative turn timer

The host configures the lobby duration through the authenticated `configure_timer` action. Only the host may choose one of `0, 30, 45, 60, 90, 120` seconds. The server places the duration and absolute deadline in the game snapshot. It schedules a timeout and checks expiry synchronously before processing each action, preventing a late card-selection request from being accepted merely because the timer callback was queued behind it. A timeout switches the active team without revealing a card. Clue submission leaves the deadline unchanged.

## Update (latest audit)

New/changed messages: `room_state` and `joined` carry a monotonically increasing `revision` (clients ignore older ones); `removed` is sent to a player the host removes; identical snapshots are not re-sent to a player; in-session auth/validation failures are `action_error` (with the request id when present). Server code is split into `lan_room_server.dart` (sockets/timers) and `server/` helpers (rules, auth, snapshots, guards).
