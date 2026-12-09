import 'install_stub.dart' if (dart.library.js_interop) 'install_web.dart'
    as impl;

/// Whether TrenHeroes can be added to the home screen from this browser.
enum InstallState {
  /// Already running as an installed app, or not a browser at all.
  installed,

  /// Android/desktop Chrome or Edge: we can show the native install dialog.
  available,

  /// iPhone/iPad Safari: the user adds it via Share → Add to Home Screen.
  ios,

  /// Browser that can't install web apps.
  none,
}

InstallState installState() => impl.installState();

/// Shows the browser's install dialog. Returns true if the user accepted.
Future<bool> promptInstall() => impl.promptInstall();
