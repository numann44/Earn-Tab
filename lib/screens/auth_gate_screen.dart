import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

class AuthGateScreen extends StatelessWidget {
  const AuthGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (authProvider.isResolvingAuth) {
          return const _AuthResolvingScreen();
        }

        if (!authProvider.isAuthenticated) {
          return const LoginScreen();
        }

        if (authProvider.hasProfileLoadError) {
          return _ProfileLoadErrorScreen(authProvider: authProvider);
        }

        if (authProvider.requiresOnboarding) {
          return const OnboardingScreen();
        }

        return const MainScreen();
      },
    );
  }
}

class _AuthResolvingScreen extends StatelessWidget {
  const _AuthResolvingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image(
                image: AssetImage('assets/icons/logoearntab.png'),
                width: 72,
                height: 72,
              ),
              SizedBox(height: 24),
              CircularProgressIndicator(
                color: Color(0xFF047A43),
                strokeWidth: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileLoadErrorScreen extends StatelessWidget {
  final AuthProvider authProvider;

  const _ProfileLoadErrorScreen({required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: Color(0xFF047A43),
                size: 56,
              ),
              const SizedBox(height: 20),
              const Text(
                'We could not load your profile.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF06183D),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                authProvider.error ??
                    'Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, height: 1.4),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: authProvider.reloadUserProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF047A43),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Try again'),
              ),
              TextButton(
                onPressed: authProvider.signOut,
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
