import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_shell.dart';

class ParkLinkApp extends ConsumerStatefulWidget {
  const ParkLinkApp({super.key});

  @override
  ConsumerState<ParkLinkApp> createState() => _ParkLinkAppState();
}

class _ParkLinkAppState extends ConsumerState<ParkLinkApp> {
  late final Future<void> _restoreFuture;

  @override
  void initState() {
    super.initState();
    _restoreFuture = ref.read(authControllerProvider).restore();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    return MaterialApp(
      title: 'ParkLink',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: FutureBuilder<void>(
        future: _restoreFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = auth.user;
          return user == null ? const AuthScreen() : HomeShell(user: user);
        },
      ),
    );
  }
}
