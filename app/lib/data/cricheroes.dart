/// CricHeroes has no public API, so we only store a link to the player's
/// public CricHeroes profile. Never scrape CricHeroes.
String? normalizeCricHeroesUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  if (!text.startsWith('http')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  final host = uri.host.toLowerCase();
  final ok = host == 'cricheroes.com' ||
      host.endsWith('.cricheroes.com') ||
      host == 'cricheroes.in' ||
      host.endsWith('.cricheroes.in');
  if (!ok) return null;
  return uri.replace(scheme: 'https').toString();
}
