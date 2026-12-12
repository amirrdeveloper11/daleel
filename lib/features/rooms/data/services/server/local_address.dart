import 'dart:io';

/// Picks the address guests should use to reach this device on the LAN.
class LocalAddress {
  const LocalAddress._();

  static Future<String> discover() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      final candidates = <({String name, String address})>[];
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          if (address.isLoopback ||
              address.type != InternetAddressType.IPv4 ||
              address.address.startsWith('169.254.')) {
            continue;
          }
          candidates.add((
            name: interface.name.toLowerCase(),
            address: address.address,
          ));
        }
      }
      candidates.sort((a, b) {
        final wifi = _wifiRank(a.name).compareTo(_wifiRank(b.name));
        return wifi != 0
            ? wifi
            : privateRank(a.address).compareTo(privateRank(b.address));
      });
      if (candidates.isNotEmpty) return candidates.first.address;
    } on SocketException {
      // Interface enumeration can fail before Wi-Fi is ready; reported below.
    }
    throw const SocketException(
      'No local IPv4 address found. Connect the host phone and guests to the same Wi-Fi or hotspot.',
    );
  }

  static int _wifiRank(String name) =>
      name.contains('wlan') || name.contains('wifi') ? 0 : 1;

  /// Lower is better: RFC 1918 ranges first, anything else last.
  static int privateRank(String address) {
    if (address.startsWith('192.168.')) return 0;
    if (address.startsWith('10.')) return 1;
    final parts = address.split('.');
    final second = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (address.startsWith('172.') &&
        second != null &&
        second >= 16 &&
        second <= 31) {
      return 2;
    }
    return 3;
  }
}
