import 'dart:js_interop';

import 'install.dart';

@JS('thInstallState')
external JSString? _thInstallState();

@JS('thInstall')
external JSPromise<JSBoolean> _thInstall();

InstallState installState() {
  try {
    return switch (_thInstallState()?.toDart) {
      'available' => InstallState.available,
      'ios' => InstallState.ios,
      'none' => InstallState.none,
      _ => InstallState.installed,
    };
  } catch (_) {
    return InstallState.none;
  }
}

Future<bool> promptInstall() async {
  try {
    return (await _thInstall().toDart).toDart;
  } catch (_) {
    return false;
  }
}
