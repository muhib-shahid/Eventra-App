
import 'package:flutter/material.dart';
import '../models/app_profile.dart';

const Color _background = Color(0xFF101014);
const Color _surface = Color(0xFF1B1B23);
const Color _accent = Color(0xFFB69CFF);
const Color _secondary = Color(0xFFAAA7B5);

class SettingsScreen extends StatelessWidget {
  final AppProfile profile;
  final VoidCallback onLogoutTap;

  const SettingsScreen({
    super.key,
    required this.profile,
    required this.onLogoutTap,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surface,
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out of your Eventra account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      onLogoutTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: _background,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Appearance',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: _surface,
            child: const ListTile(
              leading: Icon(Icons.dark_mode_outlined, color: _accent),
              title: Text('App theme'),
              subtitle: Text('Dark mode'),
              trailing: Text(
                'Active',
                style: TextStyle(
                  color: _accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'Account',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: _surface,
            child: ListTile(
              leading: const Icon(
                Icons.person_outline,
                color: _accent,
              ),
              title: const Text('Signed-in account'),
              subtitle: Text(
                profile.email,
                style: const TextStyle(color: _secondary),
              ),
            ),
          ),
          Card(
            color: _surface,
            child: ListTile(
              leading: const Icon(
                Icons.admin_panel_settings_outlined,
                color: _accent,
              ),
              title: const Text('Account type'),
              subtitle: Text(
                profile.role.toUpperCase(),
                style: const TextStyle(color: _secondary),
              ),
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'Session',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: _surface,
            child: ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
              ),
              title: const Text('Sign out'),
              subtitle: const Text(
                'Sign out of your Eventra account',
                style: TextStyle(color: _secondary),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: _secondary,
              ),
              onTap: () => _confirmLogout(context),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Eventra currently uses a dark appearance. '
            'Additional preferences can be added when their '
            'functionality is implemented.',
            style: TextStyle(
              color: _secondary,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
