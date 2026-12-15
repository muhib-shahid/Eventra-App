import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_profile.dart';
import '../services/auth_service.dart';
import 'auth_screen.dart';

const Color _gateBackground = Color(0xFF101014);
const Color _gateAccent = Color(0xFFB69CFF);

class AuthGate extends StatelessWidget {
  final Widget Function(AppProfile profile) homeBuilder;

  const AuthGate({super.key, required this.homeBuilder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.authStateChanges,
      builder: (context, snapshot) {
        final user = AuthService.currentUser;

        if (user == null) {
          return const AuthScreen();
        }

        return ProfileLoader(key: ValueKey(user.id), homeBuilder: homeBuilder);
      },
    );
  }
}

class ProfileLoader extends StatefulWidget {
  final Widget Function(AppProfile profile) homeBuilder;

  const ProfileLoader({super.key, required this.homeBuilder});

  @override
  State<ProfileLoader> createState() => _ProfileLoaderState();
}

class _ProfileLoaderState extends State<ProfileLoader> {
  late Future<AppProfile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<AppProfile> _loadProfile() async {
    final user = AuthService.currentUser;

    if (user == null) {
      throw Exception('No authenticated user found.');
    }

    final data = await AuthService.getProfile();

    if (data == null) {
      throw Exception(
        'Your profile could not be found. Please contact support.',
      );
    }

    return AppProfile.fromMap(data, user.email ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppProfile>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _gateBackground,
            body: Center(child: CircularProgressIndicator(color: _gateAccent)),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: _gateBackground,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 45,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Unable to load your profile',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _profileFuture = _loadProfile();
                        });
                      },
                      child: const Text('Try again'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await AuthService.signOut();
                      },
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: _gateBackground,
            body: Center(
              child: Text(
                'No profile data available.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        final profile = snapshot.data!;

        return widget.homeBuilder(profile);
      },
    );
  }
}
