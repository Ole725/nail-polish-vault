import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const NailPolishVaultApp());
}

class NailPolishVaultApp extends StatelessWidget {
  const NailPolishVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFFB8336A);

    return MaterialApp(
      title: 'Nail Polish Vault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const VaultHomePage(),
    );
  }
}

class VaultHomePage extends StatelessWidget {
  const VaultHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nail Polish Vault'),
        centerTitle: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      size: 40,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Deine Nagellack-Sammlung',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Noch keine Nagellacke gespeichert. '
                    'Tippe auf +, um deinen ersten Lack anzulegen.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Chip(
                    avatar: Icon(
                      Icons.offline_pin_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    label: const Text('100 % Lokal · Offline'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Grundgerüst bereit – als Nächstes bauen wir die lokale Sammlung!',
              ),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Neuer Lack'),
      ),
    );
  }
}
