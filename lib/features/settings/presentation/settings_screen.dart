import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_config.dart';
import '../../../app/design/tokens.dart';
import '../../../app/theme.dart';
import '../../my_lesson/domain/entitlement.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premium = ref.watch(entitlementProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.xl,
            Space.page,
            Space.xxxl,
          ),
          children: [
            Text(
              'PREFERENCES',
              style: text.overline.copyWith(color: scheme.primary),
            ),
            const Gap(Space.xs),
            Text('Settings', style: text.displaySmall),
            const Gap(Space.xl),
            const _PrivacyCard(),
            const _GroupLabel('Membership'),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.workspace_premium_outlined),
                title: const Text(
                  '${AppConfig.premiumName} (developer toggle)',
                ),
                subtitle: const Text('Replaced by real subscriptions later'),
                value: premium,
                onChanged: (v) =>
                    ref.read(entitlementProvider.notifier).setPremium(v),
              ),
            ),
            const _GroupLabel('About'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.auto_stories_outlined),
                    title: const Text(AppConfig.appName),
                    subtitle: const Text(
                      'Write, draw, add photos or speak. Your words stay '
                      'yours.',
                    ),
                  ),
                  const Divider(indent: Space.lg, endIndent: Space.lg),
                  ListTile(
                    leading: const Icon(Icons.article_outlined),
                    title: const Text('Licences'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: AppConfig.appName,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.sm),
      child: Text(
        label,
        style: text.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    Widget point(IconData icon, String label) => Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSecondaryContainer),
          const Gap(Space.sm),
          Expanded(
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: scheme.onSecondaryContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(Radii.lg),
              ),
              child: Icon(
                Icons.shield_outlined,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const Gap(Space.md),
            Text(
              'Private by design',
              style: text.titleLarge?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const Gap(Space.xs),
            point(Icons.lock_outline_rounded, 'Encrypted on this phone'),
            point(
              Icons.cloud_off_outlined,
              'Cloud backup is off until you turn it on',
            ),
            point(
              Icons.auto_awesome_outlined,
              'AI reads nothing unless you allow it',
            ),
          ],
        ),
      ),
    );
  }
}
