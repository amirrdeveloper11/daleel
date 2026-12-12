import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_generated_ar.dart';
import 'app_localizations_generated_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizationsGenerated
/// returned by `AppLocalizationsGenerated.of(context)`.
///
/// Applications need to include `AppLocalizationsGenerated.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations_generated.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizationsGenerated.localizationsDelegates,
///   supportedLocales: AppLocalizationsGenerated.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizationsGenerated.supportedLocales
/// property.
abstract class AppLocalizationsGenerated {
  AppLocalizationsGenerated(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizationsGenerated of(BuildContext context) {
    return Localizations.of<AppLocalizationsGenerated>(
      context,
      AppLocalizationsGenerated,
    )!;
  }

  static const LocalizationsDelegate<AppLocalizationsGenerated> delegate =
      _AppLocalizationsGeneratedDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @app_name.
  ///
  /// In en, this message translates to:
  /// **'DALEEL'**
  String get app_name;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Words bring teams together'**
  String get tagline;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Daleel'**
  String get welcome;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @create_room.
  ///
  /// In en, this message translates to:
  /// **'Create a room'**
  String get create_room;

  /// No description provided for @join_room.
  ///
  /// In en, this message translates to:
  /// **'Join a room'**
  String get join_room;

  /// No description provided for @how_to_play.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get how_to_play;

  /// No description provided for @match_history.
  ///
  /// In en, this message translates to:
  /// **'Match history'**
  String get match_history;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About Daleel'**
  String get about;

  /// No description provided for @your_name.
  ///
  /// In en, this message translates to:
  /// **'Your nickname'**
  String get your_name;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Game language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create room'**
  String get create;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join room'**
  String get join;

  /// No description provided for @room_code.
  ///
  /// In en, this message translates to:
  /// **'Room code'**
  String get room_code;

  /// No description provided for @host_ip.
  ///
  /// In en, this message translates to:
  /// **'Host IPv4 address'**
  String get host_ip;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @scan_qr.
  ///
  /// In en, this message translates to:
  /// **'Scan invitation QR'**
  String get scan_qr;

  /// No description provided for @manual_join.
  ///
  /// In en, this message translates to:
  /// **'Enter details manually'**
  String get manual_join;

  /// No description provided for @invitation.
  ///
  /// In en, this message translates to:
  /// **'Room invitation'**
  String get invitation;

  /// No description provided for @scan_instruction.
  ///
  /// In en, this message translates to:
  /// **'Scan this code from another phone on the same Wi-Fi.'**
  String get scan_instruction;

  /// No description provided for @copy_code.
  ///
  /// In en, this message translates to:
  /// **'Copy room code'**
  String get copy_code;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @players.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get players;

  /// No description provided for @player_count.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get player_count;

  /// No description provided for @waiting_for_players.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players…'**
  String get waiting_for_players;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @red_team.
  ///
  /// In en, this message translates to:
  /// **'Red team'**
  String get red_team;

  /// No description provided for @blue_team.
  ///
  /// In en, this message translates to:
  /// **'Blue team'**
  String get blue_team;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @spymaster.
  ///
  /// In en, this message translates to:
  /// **'Spymaster'**
  String get spymaster;

  /// No description provided for @operative.
  ///
  /// In en, this message translates to:
  /// **'Operative'**
  String get operative;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @host.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// No description provided for @lock_room.
  ///
  /// In en, this message translates to:
  /// **'Lock room'**
  String get lock_room;

  /// No description provided for @unlock_room.
  ///
  /// In en, this message translates to:
  /// **'Unlock room'**
  String get unlock_room;

  /// No description provided for @start_game.
  ///
  /// In en, this message translates to:
  /// **'Start game'**
  String get start_game;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @choose_team_role.
  ///
  /// In en, this message translates to:
  /// **'Choose your team and role'**
  String get choose_team_role;

  /// No description provided for @need_four.
  ///
  /// In en, this message translates to:
  /// **'At least 4 players are required.'**
  String get need_four;

  /// No description provided for @board.
  ///
  /// In en, this message translates to:
  /// **'Game board'**
  String get board;

  /// No description provided for @your_turn.
  ///
  /// In en, this message translates to:
  /// **'Your team’s turn'**
  String get your_turn;

  /// No description provided for @opponent_turn.
  ///
  /// In en, this message translates to:
  /// **'Opponent’s turn'**
  String get opponent_turn;

  /// No description provided for @give_clue.
  ///
  /// In en, this message translates to:
  /// **'Give a clue'**
  String get give_clue;

  /// No description provided for @clue_word.
  ///
  /// In en, this message translates to:
  /// **'One-word clue'**
  String get clue_word;

  /// No description provided for @clue_number.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get clue_number;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit clue'**
  String get submit;

  /// No description provided for @guesses_left.
  ///
  /// In en, this message translates to:
  /// **'Guesses left'**
  String get guesses_left;

  /// No description provided for @end_turn.
  ///
  /// In en, this message translates to:
  /// **'End turn'**
  String get end_turn;

  /// No description provided for @select_card.
  ///
  /// In en, this message translates to:
  /// **'Select a word'**
  String get select_card;

  /// No description provided for @waiting_clue.
  ///
  /// In en, this message translates to:
  /// **'Wait for your Spymaster’s clue.'**
  String get waiting_clue;

  /// No description provided for @red_wins.
  ///
  /// In en, this message translates to:
  /// **'Red team wins!'**
  String get red_wins;

  /// No description provided for @blue_wins.
  ///
  /// In en, this message translates to:
  /// **'Blue team wins!'**
  String get blue_wins;

  /// No description provided for @red_lost.
  ///
  /// In en, this message translates to:
  /// **'Red team was defeated'**
  String get red_lost;

  /// No description provided for @blue_lost.
  ///
  /// In en, this message translates to:
  /// **'Blue team was defeated'**
  String get blue_lost;

  /// No description provided for @assassin.
  ///
  /// In en, this message translates to:
  /// **'Assassin selected — the match is over.'**
  String get assassin;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get replay;

  /// No description provided for @back_home.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get back_home;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining agents'**
  String get remaining;

  /// No description provided for @no_history.
  ///
  /// In en, this message translates to:
  /// **'Your completed matches will appear here.'**
  String get no_history;

  /// No description provided for @match.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get match;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @language_setting.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get language_setting;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get error;

  /// No description provided for @connection_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check that both phones use the same Wi-Fi or hotspot.'**
  String get connection_failed;

  /// No description provided for @host_warning.
  ///
  /// In en, this message translates to:
  /// **'Keep this phone and Daleel open during the match. Closing the host app ends the room.'**
  String get host_warning;

  /// No description provided for @network_tip.
  ///
  /// In en, this message translates to:
  /// **'Some routers enable client isolation. Disable AP/client isolation or use one phone’s hotspot.'**
  String get network_tip;

  /// No description provided for @qr_invalid.
  ///
  /// In en, this message translates to:
  /// **'This QR code is not a valid Daleel invitation.'**
  String get qr_invalid;

  /// No description provided for @camera_permission.
  ///
  /// In en, this message translates to:
  /// **'Camera access is needed to scan a room QR code.'**
  String get camera_permission;

  /// No description provided for @instructions_1.
  ///
  /// In en, this message translates to:
  /// **'Two teams compete to find their agents hidden among 25 word cards.'**
  String get instructions_1;

  /// No description provided for @instructions_2.
  ///
  /// In en, this message translates to:
  /// **'Each team has one Spymaster. They see the secret key and give a one-word clue plus a number.'**
  String get instructions_2;

  /// No description provided for @instructions_3.
  ///
  /// In en, this message translates to:
  /// **'Operatives discuss the clue and tap words they believe belong to their team.'**
  String get instructions_3;

  /// No description provided for @instructions_4.
  ///
  /// In en, this message translates to:
  /// **'A correct card lets the team continue. A neutral or opponent card ends the turn.'**
  String get instructions_4;

  /// No description provided for @instructions_5.
  ///
  /// In en, this message translates to:
  /// **'The assassin ends the match immediately. Find all your agents to win.'**
  String get instructions_5;

  /// No description provided for @about_text.
  ///
  /// In en, this message translates to:
  /// **'A locally hosted word-association game inspired by Syrian hospitality, jasmine, and the geometry of old Damascus.'**
  String get about_text;

  /// No description provided for @offline_note.
  ///
  /// In en, this message translates to:
  /// **'No internet, cloud account, or external game server is required. All phones must share one local network.'**
  String get offline_note;

  /// No description provided for @nickname_error.
  ///
  /// In en, this message translates to:
  /// **'Enter a nickname between 2 and 18 characters.'**
  String get nickname_error;

  /// No description provided for @waiting_host.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host to start the game.'**
  String get waiting_host;

  /// No description provided for @connection_status.
  ///
  /// In en, this message translates to:
  /// **'Connection status'**
  String get connection_status;

  /// No description provided for @close_room.
  ///
  /// In en, this message translates to:
  /// **'Close room'**
  String get close_room;

  /// No description provided for @leave_room.
  ///
  /// In en, this message translates to:
  /// **'Leave room'**
  String get leave_room;

  /// No description provided for @room_locked.
  ///
  /// In en, this message translates to:
  /// **'The host has locked this room.'**
  String get room_locked;

  /// No description provided for @wrong_room.
  ///
  /// In en, this message translates to:
  /// **'The room code does not match this host.'**
  String get wrong_room;

  /// No description provided for @invalid_input.
  ///
  /// In en, this message translates to:
  /// **'Check the IP address, port, room code, and nickname.'**
  String get invalid_input;

  /// No description provided for @unknown_error.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get unknown_error;

  /// No description provided for @invitation_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Invitation unavailable'**
  String get invitation_unavailable;

  /// No description provided for @clear_history_confirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all locally saved match records?'**
  String get clear_history_confirm;

  /// No description provided for @version_label.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0'**
  String get version_label;

  /// No description provided for @about_footer.
  ///
  /// In en, this message translates to:
  /// **'Made for friends, families, and good clues.'**
  String get about_footer;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @rule_rejected.
  ///
  /// In en, this message translates to:
  /// **'That action is not valid in the current game state.'**
  String get rule_rejected;

  /// No description provided for @room_full.
  ///
  /// In en, this message translates to:
  /// **'This room already has 8 players.'**
  String get room_full;

  /// No description provided for @invalid_invitation.
  ///
  /// In en, this message translates to:
  /// **'The invitation token is invalid. Scan the current QR code.'**
  String get invalid_invitation;

  /// No description provided for @session_expired.
  ///
  /// In en, this message translates to:
  /// **'This player session has expired. Join again.'**
  String get session_expired;

  /// No description provided for @unauthorized.
  ///
  /// In en, this message translates to:
  /// **'This player session is not authorized.'**
  String get unauthorized;

  /// No description provided for @rate_limited.
  ///
  /// In en, this message translates to:
  /// **'Too many actions. Please slow down.'**
  String get rate_limited;

  /// No description provided for @reconnect_failed.
  ///
  /// In en, this message translates to:
  /// **'Reconnect failed. Check the host phone and local Wi-Fi.'**
  String get reconnect_failed;

  /// No description provided for @host_left.
  ///
  /// In en, this message translates to:
  /// **'The host has left the room. The room is now closed.'**
  String get host_left;

  /// No description provided for @host_timeout.
  ///
  /// In en, this message translates to:
  /// **'The host did not reconnect in time. The room is closed.'**
  String get host_timeout;

  /// No description provided for @room_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The room is no longer available. Return to the home screen.'**
  String get room_unavailable;

  /// No description provided for @host_disconnected.
  ///
  /// In en, this message translates to:
  /// **'The host connection was interrupted. Waiting for the host to reconnect…'**
  String get host_disconnected;

  /// No description provided for @player_left_notice.
  ///
  /// In en, this message translates to:
  /// **'left the room.'**
  String get player_left_notice;

  /// No description provided for @turn_timer.
  ///
  /// In en, this message translates to:
  /// **'Turn timer'**
  String get turn_timer;

  /// No description provided for @no_timer.
  ///
  /// In en, this message translates to:
  /// **'No timer'**
  String get no_timer;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get seconds;

  /// No description provided for @time_left.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get time_left;

  /// No description provided for @time_expired.
  ///
  /// In en, this message translates to:
  /// **'Time expired — turn passed'**
  String get time_expired;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @master_audio.
  ///
  /// In en, this message translates to:
  /// **'Master audio'**
  String get master_audio;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Background music'**
  String get music;

  /// No description provided for @sound_effects.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get sound_effects;

  /// No description provided for @music_volume.
  ///
  /// In en, this message translates to:
  /// **'Music volume'**
  String get music_volume;

  /// No description provided for @effects_volume.
  ///
  /// In en, this message translates to:
  /// **'Effects volume'**
  String get effects_volume;

  /// No description provided for @test_music.
  ///
  /// In en, this message translates to:
  /// **'Test music'**
  String get test_music;

  /// No description provided for @test_effect.
  ///
  /// In en, this message translates to:
  /// **'Test sound effect'**
  String get test_effect;
}

class _AppLocalizationsGeneratedDelegate
    extends LocalizationsDelegate<AppLocalizationsGenerated> {
  const _AppLocalizationsGeneratedDelegate();

  @override
  Future<AppLocalizationsGenerated> load(Locale locale) {
    return SynchronousFuture<AppLocalizationsGenerated>(
      lookupAppLocalizationsGenerated(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsGeneratedDelegate old) => false;
}

AppLocalizationsGenerated lookupAppLocalizationsGenerated(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsGeneratedAr();
    case 'en':
      return AppLocalizationsGeneratedEn();
  }

  throw FlutterError(
    'AppLocalizationsGenerated.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
