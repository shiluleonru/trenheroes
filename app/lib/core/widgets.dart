import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import 'theme.dart';

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar(this.player, {super.key, this.radius = 20});
  final PlayerProfile player;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = player.photoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: BrandColors.sky,
      foregroundImage: url == null ? null : NetworkImage(url),
      child: Text(player.initials,
          style: TextStyle(
              color: BrandColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.7)),
    );
  }
}

/// 4.0 reads as '4', 3.2 stays '3.2'.
String formatOvers(double overs) =>
    overs.toString().replaceFirst(RegExp(r'\.0$'), '');

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 6),
        child: Row(children: [
          Expanded(
            child: Text(text.toUpperCase(),
                style: const TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: BrandColors.navy)),
          ),
          ?trailing,
        ]),
      );
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            child: Column(children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: BrandColors.primary)),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ),
      );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  const ErrorView(this.error, {super.key});
  final Object error;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Something went wrong.\n$error',
              textAlign: TextAlign.center),
        ),
      );
}

void showSnack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

extension AsyncViewX<T> on AsyncValue<T> {
  /// Renders data with consistent loading and error states.
  Widget view(Widget Function(T data) builder) => when(
        data: builder,
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
      );
}
