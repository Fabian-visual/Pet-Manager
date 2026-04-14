import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router/app_router.dart';
import 'core/providers/settings_provider.dart';
import 'core/theme/app_theme.dart';
import 'shared/services/firebase_push_service.dart';

class PetManagerApp extends ConsumerStatefulWidget {
  const PetManagerApp({super.key});

  @override
  ConsumerState<PetManagerApp> createState() => _PetManagerAppState();
}

class _PetManagerAppState extends ConsumerState<PetManagerApp> {
  bool _isInit = false;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    await _setupInitialSettings();
    if (mounted) {
      setState(() => _isInit = true);
    }
    _setupAuthListener();
  }

  Future<void> _setupInitialSettings() async {
    await SettingsService.init();
    
    ref.read(pushNotifProvider.notifier).state = SettingsService.getBool('push_notif');
    ref.read(localNotifProvider.notifier).state = SettingsService.getBool('local_notif');
    
    final themeStr = SettingsService.getString('theme_mode');
    ref.read(darkModeProvider.notifier).state = 
        themeStr == 'light' ? ThemeMode.light : 
        themeStr == 'dark' ? ThemeMode.dark : ThemeMode.system;
  }

  void _setupAuthListener() {
    
    Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn) {
        
        if (mounted) {
          await FirebasePushService.instance.initialize(context);
        }
      } else if (event == AuthChangeEvent.signedOut) {
        
        await FirebasePushService.instance.limpiarToken();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(darkModeProvider);

    return MaterialApp.router(
      title: 'Pet Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        if (!_isInit) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return child ?? const SizedBox();
      },
    );
  }
}
