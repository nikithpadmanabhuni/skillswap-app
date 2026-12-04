import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/auth_service.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) showSnack(context, 'Could not open the link.');
    }
  }

  Future<void> _toggleSetting(UserDoc me, NotificationSettings next) async {
    try {
      await ref
          .read(firestoreServiceProvider)
          .saveProfile(me.id, notificationSettings: next);
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save setting.');
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This permanently deletes your SkillSwap Campus account, profile, skills and notifications. '
          'Sessions and reviews you took part in may remain visible to the other student. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).deleteAccount();
      // Auth gate routes to login.
    } catch (e) {
      if (mounted) showSnack(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final user = ref.watch(authStateProvider).valueOrNull;
    final settings = me?.notificationSettings ?? const NotificationSettings();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('Account'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded, color: AppColors.brand),
                  title: Text(me?.name ?? 'Student', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(user?.email ?? ''),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: AppColors.brand),
                  title: const Text('Edit profile'),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.hint),
                  onTap: () => context.push('/profile/edit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Notifications'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('All notifications'),
                  value: settings.all,
                  activeTrackColor: AppColors.brand,
                  onChanged: me == null
                      ? null
                      : (v) => _toggleSetting(
                            me,
                            NotificationSettings(
                              all: v,
                              sessionReminders: settings.sessionReminders,
                              swapRequests: settings.swapRequests,
                              emailDigest: settings.emailDigest,
                              smsAlerts: settings.smsAlerts,
                            ),
                          ),
                ),
                const Divider(indent: 16),
                SwitchListTile(
                  title: const Text('Session reminders'),
                  value: settings.sessionReminders,
                  activeTrackColor: AppColors.brand,
                  onChanged: me == null
                      ? null
                      : (v) => _toggleSetting(
                            me,
                            NotificationSettings(
                              all: settings.all,
                              sessionReminders: v,
                              swapRequests: settings.swapRequests,
                              emailDigest: settings.emailDigest,
                              smsAlerts: settings.smsAlerts,
                            ),
                          ),
                ),
                const Divider(indent: 16),
                SwitchListTile(
                  title: const Text('Swap requests'),
                  value: settings.swapRequests,
                  activeTrackColor: AppColors.brand,
                  onChanged: me == null
                      ? null
                      : (v) => _toggleSetting(
                            me,
                            NotificationSettings(
                              all: settings.all,
                              sessionReminders: settings.sessionReminders,
                              swapRequests: v,
                              emailDigest: settings.emailDigest,
                              smsAlerts: settings.smsAlerts,
                            ),
                          ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 8, left: 4),
            child: Text(
              'Notifications appear inside the app. SkillSwap does not send push, email or SMS alerts.',
              style: TextStyle(color: AppColors.hint, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: AppColors.brand),
                  title: const Text('About SkillSwap Campus'),
                  subtitle: const Text('Peer-to-peer skill exchange. Every session is free.'),
                  onTap: () => _showAbout(context),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: AppColors.brand),
                  title: const Text('Use the web app'),
                  subtitle: const Text(kSiteUrl),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.hint),
                  onTap: () => _open(kSiteUrl),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.brand),
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.hint),
                  onTap: () => _open(kPrivacyUrl),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.mail_outline_rounded, color: AppColors.brand),
                  title: const Text('Contact support'),
                  subtitle: const Text(kSupportEmail),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.hint),
                  onTap: () => _open('mailto:$kSupportEmail?subject=SkillSwap%20Campus%20support'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    await ref.read(authServiceProvider).signOut();
                  },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _deleteAccount,
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
            label: const Text('Delete account', style: TextStyle(color: AppColors.danger)),
          ),
          const SizedBox(height: 32),
          const Center(
            child: Text(
              '$kAppName · $kDeveloperName\n$kCreditLine',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.hint, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: kAppName,
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.brand, AppColors.ocean]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 30),
      ),
      children: const [
        Text(
          'SkillSwap Campus is a peer-to-peer skill exchange for students. '
          'Teach what you know, learn what you don\'t — every session is free, and reviews build your reputation.\n\n'
          'Developed by $kDeveloperName.\n$kCreditLine',
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
      );
}
