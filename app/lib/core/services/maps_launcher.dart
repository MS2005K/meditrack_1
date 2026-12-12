import 'package:url_launcher/url_launcher.dart';

/// Opens turn-by-turn navigation to an address in Google Maps (or the phone's
/// default maps app / browser if Google Maps is not installed).
abstract final class MapsLauncher {
  static Uri directionsUri(String address) =>
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': address,
        'travelmode': 'driving',
      });

  static Uri searchUri(String address) =>
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address});

  /// Returns false when nothing on the phone could open the link.
  static Future<bool> directions(String address) =>
      _open(directionsUri(address));

  static Future<bool> show(String address) => _open(searchUri(address));

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }
}
