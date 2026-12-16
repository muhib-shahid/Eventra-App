
import 'package:flutter/material.dart';
import '../models/app_profile.dart';

const Color _background = Color(0xFF101014);
const Color _surface = Color(0xFF1B1B23);
const Color _accent = Color(0xFFB69CFF);
const Color _secondary = Color(0xFFAAA7B5);

class PersonalInformationScreen extends StatelessWidget {
  final AppProfile profile;

  const PersonalInformationScreen({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Personal Information'),
        backgroundColor: _background,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 15),
          Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: const Color(0xFF3A3150),
              child: Text(
                profile.fullName.isNotEmpty
                    ? profile.fullName[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  color: _accent,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Center(
            child: Text(
              profile.fullName,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 7),
          const Center(
            child: Text(
              'Your Eventra account information',
              style: TextStyle(color: _secondary),
            ),
          ),
          const SizedBox(height: 30),
          _InformationTile(
            icon: Icons.person_outline,
            title: 'Full name',
            value: profile.fullName,
          ),
          _InformationTile(
            icon: Icons.email_outlined,
            title: 'Email address',
            value: profile.email,
          ),
          _InformationTile(
            icon: Icons.verified_user_outlined,
            title: 'Account role',
            value: profile.role.toUpperCase(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: _accent),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your account information is currently displayed '
                    'from your registered Eventra profile.',
                    style: TextStyle(
                      color: _secondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InformationTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InformationTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _surface,
      margin: const EdgeInsets.only(bottom: 13),
      child: ListTile(
        leading: Icon(icon, color: _accent),
        title: Text(
          title,
          style: const TextStyle(
            color: _secondary,
            fontSize: 12,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
