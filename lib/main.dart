import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'firebase_options.dart';
import 'screens/checkin_screen.dart';
import 'screens/draw_screen.dart';
import 'screens/futs_screen.dart';
import 'screens/list_screen.dart';
import 'state.dart';
import 'theme.dart';

const _localOnly = bool.fromEnvironment('SOCIETY_LOCAL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(SocietyApp(store: FutStore(prefs, backend: await _backend())));
}

/// Grupos usam o Firestore. Por enquanto só na web (o app do iPhone); no
/// Android os futs ficam só no aparelho.
///
/// Com --dart-define=SOCIETY_LOCAL=true nada vai para o Firestore: serve para
/// testar sem mexer nos futs de verdade.
Future<Backend?> _backend() async {
  if (_localOnly || !kIsWeb || !firebaseConfigured) return null;
  try {
    await Firebase.initializeApp(options: firebaseWebOptions);
    return FirestoreBackend();
  } catch (e) {
    debugPrint('Firebase indisponível: $e');
    return null;
  }
}

class SocietyApp extends StatelessWidget {
  const SocietyApp({super.key, required this.store});
  final FutStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Society',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.light,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => _PhoneWidth(child: child!),
      home: FutsScreen(store: store),
    );
  }
}

/// No computador o app fica numa coluna central, do tamanho de um celular largo.
class _PhoneWidth extends StatelessWidget {
  const _PhoneWidth({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: tile,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ClipRect(child: child),
      ),
    ),
  );
}

enum FutTab { list, draw, checkin }

/// Um fut aberto: abas Lista, Sorteio e Chamada.
class FutScreen extends StatefulWidget {
  const FutScreen({super.key, required this.fut, this.tab = FutTab.list});
  final Fut fut;
  final FutTab tab;

  @override
  State<FutScreen> createState() => _FutScreenState();
}

class _FutScreenState extends State<FutScreen> {
  late int _tab = widget.tab.index;

  @override
  Widget build(BuildContext context) {
    final fut = widget.fut;
    return ListenableBuilder(
      listenable: fut,
      builder: (context, _) {
        final pages = [
          ListScreen(state: fut),
          DrawScreen(state: fut),
          CheckinScreen(state: fut),
        ];
        return Scaffold(
          body: IndexedStack(index: _tab, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.list_alt_outlined),
                selectedIcon: const Icon(Icons.list_alt),
                label: 'Lista (${fut.players.length})',
              ),
              const NavigationDestination(
                icon: Icon(Icons.shuffle_outlined),
                selectedIcon: Icon(Icons.shuffle),
                label: 'Sorteio',
              ),
              const NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: 'Chamada',
              ),
            ],
          ),
        );
      },
    );
  }
}
