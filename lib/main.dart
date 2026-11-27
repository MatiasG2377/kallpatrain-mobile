import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'data/repositories/auth_repository.dart';
import 'routing/router.dart';
import 'ui/core/themes/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: buildRemoteProviders(),
      child: const KallpaTrainApp(),
    ),
  );
}

/// Widget raíz que conserva una única instancia de [GoRouter] durante su ciclo de vida.
class KallpaTrainApp extends StatefulWidget {
  const KallpaTrainApp({super.key, this.router});

  final GoRouter? router;

  @override
  State<KallpaTrainApp> createState() => _KallpaTrainAppState();
}

class _KallpaTrainAppState extends State<KallpaTrainApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter(context.read<AuthRepository>());
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KallpaTrain',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: _router,
    );
  }
}
