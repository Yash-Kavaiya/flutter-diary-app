import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../my_lesson/domain/entitlement.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(entitlementProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Privacy'),
            subtitle: Text(
              'Your diary is stored encrypted on this phone. '
              'Cloud backup and AI are off until you turn them on.',
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.workspace_premium_outlined),
            title: const Text('${AppConfig.premiumName} (developer toggle)'),
            subtitle: const Text('Replaced by real subscriptions later'),
            value: premium,
            onChanged: (v) =>
                ref.read(entitlementProvider.notifier).setPremium(v),
          ),
          const AboutListTile(
            applicationName: AppConfig.appName,
            icon: Icon(Icons.info_outline),
          ),
        ],
      ),
    );
  }
}
