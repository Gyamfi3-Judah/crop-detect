import 'package:flutter/material.dart';

import 'data/local_store.dart';
import 'models/app_models.dart';
import 'screens/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AgriSightApp());
}

class AgriSightApp extends StatefulWidget {
  const AgriSightApp({super.key});

  @override
  State<AgriSightApp> createState() => _AgriSightAppState();
}

class _AgriSightAppState extends State<AgriSightApp> {
  FarmerProfile? _profile;
  Object? _loadError;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await LocalStore.instance.loadProfile();
      if (mounted) {
        setState(() {
          _profile = profile ??
              const FarmerProfile(
                farmSizeHectares: 0,
                language: AdvisoryLanguage.english,
              );
          _isLoadingProfile = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadError = error;
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _saveProfile(FarmerProfile profile) async {
    await LocalStore.instance.saveProfile(profile);
    if (mounted) setState(() => _profile = profile);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgriSight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6B3F),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8F3),
      ),
      home: _loadError != null
          ? _StartupError(error: _loadError!)
          : _isLoadingProfile || _profile == null
              ? const _LoadingScreen()
              : AppShell(profile: _profile!, onSaveProfile: _saveProfile),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not load your local profile.\n$error'),
        ),
      ),
    );
  }
}
