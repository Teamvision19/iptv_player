import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What kind of device the app runs on.
abstract final class Device {
  static const _channel = MethodChannel('iptv_player/device');

  /// An Android TV: driven by a remote, with no touch screen.
  static bool get isTv => debugTvOverride ?? _isTv;
  static bool _isTv = false;

  /// Tests set this to render the TV layout.
  @visibleForTesting
  static bool? debugTvOverride;

  /// Reads the device kind once at startup. Anything but an Android TV
  /// answers false, including a failed call.
  static Future<void> init() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _isTv = await _channel.invokeMethod<bool>('isTv') ?? false;
    } on PlatformException {
      _isTv = false;
    }
  }
}
