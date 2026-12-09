import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'install.dart';
import 'theme.dart';

/// "Install TrenHeroes" card shown in the browser until the app is installed.
/// Android/Chrome: native install dialog. iPhone: Add to Home Screen steps.
class InstallBanner extends StatefulWidget {
  const InstallBanner({super.key, this.onDark = false});

  /// Use light text for the blue sign-in screen.
  final bool onDark;

  @override
  State<InstallBanner> createState() => _InstallBannerState();
}

class _InstallBannerState extends State<InstallBanner> {
  InstallState _state = installState();
  bool _dismissed = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Chrome fires its install event a moment after load; check again briefly.
    var checks = 0;
    _poll = Timer.periodic(const Duration(seconds: 1), (t) {
      final s = installState();
      if (s != _state && mounted) setState(() => _state = s);
      if (++checks >= 10) t.cancel();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _install() async {
    if (_state == InstallState.ios) {
      await showModalBottomSheet(
          context: context, builder: (_) => const IosInstallSteps());
      return;
    }
    await promptInstall();
    if (mounted) setState(() => _state = installState());
  }

  @override
  Widget build(BuildContext context) {
    final show = !_dismissed &&
        (_state == InstallState.available || _state == InstallState.ios);
    if (!show) return const SizedBox.shrink();
    final fg = widget.onDark ? Colors.white : BrandColors.navy;
    return Card(
      key: const Key('installBanner'),
      color: widget.onDark ? Colors.white.withValues(alpha: 0.12) : BrandColors.sky,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(children: [
          Icon(Icons.install_mobile, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Install TrenHeroes on your phone for the full app experience.',
                style: TextStyle(color: fg)),
          ),
          TextButton(
            onPressed: _install,
            style: TextButton.styleFrom(
                foregroundColor: widget.onDark ? Colors.white : BrandColors.primary),
            child: const Text('Install',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          IconButton(
            tooltip: 'Not now',
            icon: Icon(Icons.close, color: fg, size: 18),
            onPressed: () => setState(() => _dismissed = true),
          ),
        ]),
      ),
    );
  }
}

class IosInstallSteps extends StatelessWidget {
  const IosInstallSteps({super.key});

  @override
  Widget build(BuildContext context) {
    Widget step(int n, IconData icon, String text) => ListTile(
          leading: CircleAvatar(
              backgroundColor: BrandColors.sky,
              child: Text('$n',
                  style: const TextStyle(
                      color: BrandColors.primary, fontWeight: FontWeight.w700))),
          title: Text(text),
          trailing: Icon(icon, color: BrandColors.primary),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Install TrenHeroes on iPhone',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: BrandColors.navy)),
          const SizedBox(height: 8),
          step(1, Icons.ios_share, 'In Safari, tap the Share button'),
          step(2, Icons.add_box_outlined, 'Tap "Add to Home Screen"'),
          step(3, Icons.check_circle_outline, 'Tap "Add", then open TrenHeroes from your home screen'),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text('Using Chrome on iPhone? Open the link in Safari first.',
                style: TextStyle(color: Colors.black54)),
          ),
        ]),
      ),
    );
  }
}
