import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'data/vault_controller.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppTheme.pitchBlack,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.surfaceDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const NailPolishVaultApp());
}

class NailPolishVaultApp extends StatefulWidget {
  const NailPolishVaultApp({
    super.key,
    this.controller,
  });

  final VaultController? controller;

  @override
  State<NailPolishVaultApp> createState() => _NailPolishVaultAppState();
}

class _NailPolishVaultAppState extends State<NailPolishVaultApp> {
  late final VaultController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? VaultController();
    if (_controller.isLoading) {
      _controller.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nail Polish Vault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.oledDark,
      darkTheme: AppTheme.oledDark,
      themeMode: ThemeMode.dark,
      home: HomeShell(controller: _controller),
    );
  }
}
