/// Compile-time switches that differ between how the app is distributed.
///
/// Build for Google Play with `--dart-define=STORE=play` (and
/// `--android-project-arg=store=play`, which removes the install permission
/// from the manifest). Play does not allow an app to replace itself, so the
/// GitHub updater is compiled out of the user interface in that build.
abstract final class BuildConfig {
  static const String store = String.fromEnvironment('STORE');

  static const bool isPlayBuild = store == 'play';

  /// The in-app APK updater (GitHub releases) is only offered outside Play.
  static const bool updaterAvailable = !isPlayBuild;
}
