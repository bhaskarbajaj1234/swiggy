import 'dart:developer' as developer;

/// Structured logger avoiding `print`.
class AppLogger {
  const AppLogger._();

  static void info(String tag, String message) {
    developer.log(message, name: 'SwiggyStay/$tag', level: 800);
  }

  static void warn(String tag, String message, [Object? error]) {
    developer.log(message, name: 'SwiggyStay/$tag', level: 900, error: error);
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    developer.log(
      message,
      name: 'SwiggyStay/$tag',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
