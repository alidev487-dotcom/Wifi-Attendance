import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/wifi_network_model.dart';
import '../../../providers/app_providers.dart';

final _wifiListProvider = StreamProvider<List<WifiNetworkModel>>((ref) {
  final user = ref.watch(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
  if (user == null) return Stream.value([]);
  return FirebaseFirestore.instance
      .collection(AppConfig.colWifiNetworks)
      .where('companyId', isEqualTo: user.companyId)
      .snapshots()
      .map((s) => s.docs.map(WifiNetworkModel.fromFirestore).toList());
});

class WifiConfigScreen extends ConsumerWidget {
  const WifiConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_wifiListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Wi-Fi Configuration')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (networks) => networks.isEmpty
            ? const Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.wifi_off, size: 64, color: AppColors.textHint),
                  SizedBox(height: 16),
                  Text('No Wi-Fi networks configured.', style: TextStyle(color: AppColors.textSecondary)),
                  SizedBox(height: 8),
                  Text('Tap + to add company Wi-Fi networks.',
                      style: TextStyle(color: AppColors.textHint, fontSize: 13)),
                ]),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: networks.length,
                itemBuilder: (_, i) => _WifiTile(network: networks[i]),
              ),
      ),
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final ssidCtrl = TextEditingController();
    final bssidCtrl = TextEditingController();
    final labelCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Wi-Fi Network'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label (e.g., Floor 1)')),
          const SizedBox(height: 8),
          TextField(controller: ssidCtrl, decoration: const InputDecoration(labelText: 'SSID (Network Name)')),
          const SizedBox(height: 8),
          TextField(controller: bssidCtrl, decoration: const InputDecoration(labelText: 'BSSID (MAC Address)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
              if (user == null) return;
              await FirebaseFirestore.instance.collection(AppConfig.colWifiNetworks).add({
                'companyId': user.companyId,
                'ssid': ssidCtrl.text.trim(),
                'bssid': bssidCtrl.text.trim(),
                'label': labelCtrl.text.trim(),
                'isActive': true,
                'addedBy': user.id,
                'createdAt': FieldValue.serverTimestamp(),
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _WifiTile extends StatelessWidget {
  final WifiNetworkModel network;
  const _WifiTile({required this.network});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          network.isActive ? Icons.wifi : Icons.wifi_off,
          color: network.isActive ? AppColors.success : AppColors.textHint,
        ),
        title: Text(network.label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SSID: ${network.ssid}'),
          Text('BSSID: ${network.bssid}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        trailing: Switch(
          value: network.isActive,
          onChanged: (v) {
            FirebaseFirestore.instance
                .collection(AppConfig.colWifiNetworks)
                .doc(network.id)
                .update({'isActive': v});
          },
        ),
      ),
    );
  }
}
