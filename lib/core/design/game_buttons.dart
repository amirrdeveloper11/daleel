import 'dart:async';

import 'package:flutter/material.dart';

import '../audio/audio_manager.dart';
import 'damascus_colors.dart';
import 'haptics.dart';

/// Primary call-to-action: brass-gradient plate with a press animation,
/// haptic tick and the shared UI click sound.
class GoldButton extends StatefulWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool compact;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _tap() {
    Haptics.light();
    unawaited(AudioManager.instance.playEffect('button_click'));
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.compact ? 44.0 : 58.0;
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: _enabled ? _tap : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: DmSpace.fast,
          child: Opacity(
            opacity: _enabled || widget.loading ? 1 : 0.5,
            child: Container(
              height: height,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                gradient: Dm.goldGradient,
                borderRadius: BorderRadius.circular(height / 2.6),
                boxShadow: [
                  BoxShadow(
                    color: Dm.gold.withValues(alpha: _pressed ? 0.15 : 0.32),
                    blurRadius: _pressed ? 8 : 20,
                    offset: const Offset(0, 6),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 0.8,
                ),
              ),
              child: widget.loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Dm.navy,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: Dm.navy, size: 22),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Dm.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: widget.compact ? 14 : 17,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary action: translucent plate with a brass outline.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Dm.gold : Dm.teal;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Material(
        color: fg.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          side: BorderSide(color: fg.withValues(alpha: 0.55)),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 16 : 20),
          ),
          onTap: onPressed == null
              ? null
              : () {
                  Haptics.selection();
                  unawaited(AudioManager.instance.playEffect('button_click'));
                  onPressed!();
                },
          child: Container(
            height: compact ? 44 : 54,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: fg, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: compact ? 13 : 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
