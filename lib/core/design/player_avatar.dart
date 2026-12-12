import 'package:flutter/material.dart';

import 'damascus_colors.dart';

/// Round avatar showing the player's initial inside a team-coloured ring,
/// with a crown for the host and a connection dot.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    this.team,
    this.isHost = false,
    this.connected = true,
    this.size = 46,
  });

  final String name;
  final String? team;
  final bool isHost;
  final bool connected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ring = team == null ? Dm.gold.withValues(alpha: 0.7) : Dm.team(team);
    final initial = name.trim().isEmpty
        ? '?'
        : String.fromCharCodes(name.trim().runes.take(1)).toUpperCase();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [ring.withValues(alpha: 0.55), Dm.midnight],
              ),
              border: Border.all(color: ring, width: 2),
              boxShadow: [
                BoxShadow(color: ring.withValues(alpha: 0.35), blurRadius: 10),
              ],
            ),
            child: Opacity(
              opacity: connected ? 1 : 0.45,
              child: Text(
                initial,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: size * 0.4,
                ),
              ),
            ),
          ),
          if (isHost)
            PositionedDirectional(
              top: -size * 0.22,
              end: -size * 0.06,
              child: Icon(
                Icons.workspace_premium_rounded,
                size: size * 0.42,
                color: Dm.gold,
              ),
            ),
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: connected ? Dm.success : Dm.danger,
                border: Border.all(color: Dm.navy, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
