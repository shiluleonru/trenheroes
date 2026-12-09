/// Google Maps links for grounds. We only store and open links, so no Maps
/// API key or billing is needed.
library;

const _mapsHosts = {
  'maps.google.com',
  'www.google.com',
  'google.com',
  'maps.app.goo.gl',
  'goo.gl',
  'www.google.co.in',
  'google.co.in',
  'maps.google.co.in',
};

/// Returns a cleaned https Google Maps link, or null if [input] isn't one.
String? normalizeMapsUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  // Shared text from the Maps app often has words before the link.
  final link = RegExp(r'https?://\S+').firstMatch(text);
  if (link != null) text = link.group(0)!;
  if (!text.startsWith('http')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final host = uri.host.toLowerCase();
  if (!_mapsHosts.contains(host)) return null;
  final isMaps = host.startsWith('maps.') ||
      uri.path.startsWith('/maps') ||
      (host == 'goo.gl' && uri.path.startsWith('/maps'));
  if (!isMaps) return null;
  return uri.replace(scheme: 'https').toString();
}

/// A Google Maps search for a place name, used when a practice has no link.
String mapsSearchUrl(String place) =>
    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': place})
        .toString();
