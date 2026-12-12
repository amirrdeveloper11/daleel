import 'dart:developer' as developer;

/// Minimal structured logger. It never receives tokens, room codes or other
/// secrets: callers pass a short event name plus an optional error object.
class AppLog {
  const AppLog._();

  static void warn(String event, [Object? error]) => developer.log(
    error == null ? event : '$event: ${error.runtimeType}',
    name: 'daleel',
    level: 900,
  );

  static void info(String event) =>
      developer.log(event, name: 'daleel', level: 800);
}
