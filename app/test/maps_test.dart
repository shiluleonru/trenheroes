import 'package:flutter_test/flutter_test.dart';
import 'package:trenheroes/data/maps.dart';

void main() {
  test('accepts Google Maps share links', () {
    expect(normalizeMapsUrl('https://maps.app.goo.gl/AbC123'),
        'https://maps.app.goo.gl/AbC123');
    expect(normalizeMapsUrl('Office ground https://maps.app.goo.gl/AbC123'),
        'https://maps.app.goo.gl/AbC123');
    expect(normalizeMapsUrl('https://www.google.com/maps/place/Kochi/@9.9,76.2'),
        'https://www.google.com/maps/place/Kochi/@9.9,76.2');
    expect(normalizeMapsUrl('maps.google.com/?q=Technopark'),
        'https://maps.google.com/?q=Technopark');
  });

  test('rejects other links', () {
    expect(normalizeMapsUrl(''), isNull);
    expect(normalizeMapsUrl('https://evil.io/maps'), isNull);
    expect(normalizeMapsUrl('https://www.google.com/search?q=ground'), isNull);
  });

  test('search link for a ground without a saved link', () {
    expect(mapsSearchUrl('Office ground'),
        'https://www.google.com/maps/search/?api=1&query=Office+ground');
  });
}
