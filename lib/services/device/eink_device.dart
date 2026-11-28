import 'package:wakaranai/main.dart';
import 'package:wakaranai/services/device/device_capabilities.dart';

class EinkDevice {
  EinkDevice._();

  static const List<String> _brands = <String>[
    'onyx',
    'boox',
    'bigme',
    'meebook',
    'likebook',
    'boyue',
    'pocketbook',
    'tolino',
    'kobo',
    'ratta',
    'supernote',
    'dasung',
  ];

  static bool matches(String manufacturerAndModel) {
    final String normalized = manufacturerAndModel.trim().toLowerCase();
    if (normalized.isEmpty) {
      return false;
    }
    return _brands.any(normalized.contains);
  }

  static Future<bool> detect() async {
    try {
      final DeviceInfo? device = await DeviceCapabilities.device();
      if (device == null) {
        return false;
      }
      return matches(device.model);
    } catch (error) {
      logger.w('Could not tell whether this is an e-ink device: $error');
      return false;
    }
  }
}
