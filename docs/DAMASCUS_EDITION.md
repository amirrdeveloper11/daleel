# DALEEL — Damascus Edition (UI/UX redesign)

Game rules, engine, LAN protocol, Provider wiring, audio and ar/en support are unchanged. The redesign is presentation-only, plus one new setting (haptics) and one new offline feature (the guide).

## Verification status — read first
No Flutter SDK was available. **Nothing in this edition was compiled or run with Flutter** (`flutter analyze`, `flutter test`, device/emulator, visual inspection: all NOT done). Executed with a plain Dart VM only: `dart format` (clean), parser-level scan of all Flutter files for syntax errors (none found; SDK-type errors are expected noise), and 109 pure-Dart tests in total (engine, validators, room rules, real-socket server, guide, asset/font/translation integrity), run through a small stand-in test runner, not `flutter test`. Widget tests in `test/widgets/` are written but unexecuted. Expect to fix small compile/visual issues on first `flutter analyze` / run, especially: variable-font weight rendering (Cairo/Reem Kufi), card flip perspective, and layouts on very small screens.

## Design system (`lib/core/design/`)
- `damascus_colors.dart` — `Dm` palette (midnight navy, deep Damascus teal, emerald, antique gold, copper, ivory) + team colours (red/lapis blue chosen for contrast; cards also carry shape marks) + `DmSpace` spacing/radii/motion.
- `damascus_patterns.dart` — painters: eight-point-star (khatam) lattice, brass frame with corner diamonds, team shape marks.
- `damascus_background.dart` — `DamascusBackground` / `DamascusScaffold` (gradient + static pattern + slow lantern glow; honours "reduce motion").
- `game_buttons.dart` (`GoldButton`, `GhostButton` with press animation, haptic, click sound), `damascus_panel.dart` (`DamascusPanel`, `DamascusHeading`), `player_avatar.dart`, `entrance.dart`, `haptics.dart`.
- Theme (`core/theme/daleel_theme.dart`): light + dark Material 3 themes with dialog, sheet, input, button, switch, slider, snackbar styling. Fonts: Cairo (body, Arabic+Latin) and Reem Kufi (display), both SIL OFL, licences in `assets/fonts/`.

## Screens
Splash (elastic logo entrance, fade transition) · Home (hero, Create/Join, guide card, history/about) · Tutorial/onboarding (6 steps, practice cards, replayable from Home) · Create room · Join room (styled room-code field) · Lobby (room-code panel, avatars, ready badges, live connection, guide hints, gold Start) · Game board (flip cards, team HUD, animated turn banner + clue, timer, guide strip) · Results (animated trophy/skull, confetti on wins, match stats, rematch/home) · Settings (panels, segmented theme, haptics, guide note) · History, Scoreboard, About, QR screens (Damascus scaffold + themed components).

## Animations / feel
Card 3-D flip (480 ms, no animation for already-revealed cards or reduced motion), team-pill glow and score transitions, turn-banner slide, staggered entrances, confetti, pulsing guide emblem, button press scale, haptic feedback (setting, persisted), existing sound effects retained.

## DALEEL Guide (رفيق دليل) — offline, rule-based
`features/guide/`: `GuideTipEngine` is a deterministic rule table (not an AI model; the UI says so in Settings). Its input type `GuideContext` contains only the viewer's own team/role, turn/clue booleans, timer flag and lobby readiness — it has no field for card colours or other players' secrets, so it cannot leak them. No network, no dependency. Tests: `test/guide/`.

## Limitations
- Not compiled/visually verified (see above). Screens were restyled by wrapping existing logic; some secondary screens (history, about, scoreboard, QR) only received the scaffold/theme treatment, not bespoke layouts.
- The guide's "time running out" tip is implemented in the engine and tested but the board does not yet feed it live seconds (it needs a ticking input); other tips are live.
- "Player contributions" on the result screen are not shown: the engine does not record per-player actions. Local achievements were not added.
- No new image assets were created; decoration is drawn procedurally (patterns, emblem). `lib/l10n/*generated*` remain unused legacy files.

## Follow-up pass
- Guide timer tip is now live: `TurnTimer` publishes remaining seconds through an optional `ValueNotifier<int?>` (updated via microtask, never mid-build); `GameScreen` owns and disposes it and feeds `GuideContext.secondsLeft`. Engine, protocol and timer authority are untouched.
- Android launcher icons generated from the existing logo SVGs: legacy, round, adaptive (foreground/background/monochrome) for all densities, plus a 512 px Play Store icon, staged in `assets/branding/android/` with install steps (the archive has no `android/` folder). Rendered with CairoSVG; checked by inspecting a circle-masked 432 px and 48 px preview only, not on a device.
