import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../data/models/wifi_network_model.dart';

class WifiService {
  final NetworkInfo _networkInfo = NetworkInfo();

  Future<String?> getCurrentSSID() async {
    final status = await Permission.location.status;
    if (!status.isGranted) return null;
    try {
      final ssid = await _networkInfo.getWifiName();
      // Remove surrounding quotes on Android
      return ssid?.replaceAll('"', '');
    } catch (_) {
      return null;
    }
  }

  Future<String?> getCurrentBSSID() async {
    final status = await Permission.location.status;
    if (!status.isGranted) return null;
    try {
      return await _networkInfo.getWifiBSSID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, String?>> getCurrentWifiInfo() async {
    return {
      'ssid': await getCurrentSSID(),
      'bssid': await getCurrentBSSID(),
    };
  }

  /// Returns the matching approved network or null.
  Future<WifiNetworkModel?> isConnectedToApprovedWifi(
    List<WifiNetworkModel> approvedNetworks,
  ) async {
    final info = await getCurrentWifiInfo();
    final ssid = info['ssid'];
    final bssid = info['bssid'];

    if (ssid == null || ssid.isEmpty) return null;

    for (final network in approvedNetworks.where((n) => n.isActive)) {
      final ssidMatch = network.ssid.toLowerCase() == ssid.toLowerCase();
      // BSSID match is stricter; fallback to SSID-only on iOS where BSSID may be unavailable
      final bssidMatch = bssid == null || bssid.isEmpty
          ? true
          : network.bssid.toLowerCase() == bssid.toLowerCase();

      if (ssidMatch && bssidMatch) return network;
    }
    return null;
  }
}
