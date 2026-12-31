/// アプリのバージョン表示。
///
/// 公開用のビルド（GitHub Actions）で、ビルドした日時（日本時間）を
/// `--dart-define="BUILD_DATE=2026/12/31 20:05"` の形で渡す。
/// 自分の PC で動かしたときは渡されないので「開発版」と表示する。
const String buildDate = String.fromEnvironment('BUILD_DATE');

/// 「Ver.2026/12/31 20:05」のような表示用の文字。
String get appVersionLabel => buildDate.isEmpty ? 'Ver.開発版' : 'Ver.$buildDate';
