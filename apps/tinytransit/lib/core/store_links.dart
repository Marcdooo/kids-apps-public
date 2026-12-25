import 'package:flutter/services.dart';

/// Opens the Amazon Appstore (Fire tablets and Fire TV) through the native StoreLauncher.
/// Both calls return false when nothing could be opened; they never throw.
class StoreLinks {
  StoreLinks._();

  static const MethodChannel channel = MethodChannel('marcdooo/store');

  /// This app's package name (its Appstore id).
  static const String package = 'com.marcdooo.tinytransit';

  /// All apps of the same developer.
  static Future<bool> openMoreApps() => _open(true);

  /// This app's own page, with the reviews.
  static Future<bool> openRate() => _open(false);

  static Future<bool> _open(bool all) async {
    try {
      final ok = await channel
          .invokeMethod<bool>('open', {'package': package, 'all': all});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
