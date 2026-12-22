import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'data/sqlite_repository.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Data is saved in SQLite on the phone. Swap for ApiRepository once the
  // backend is connected.
  final state = AppState(SqliteRepository());
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const ParchiPeApp()));
}

class ParchiPeApp extends StatelessWidget {
  const ParchiPeApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'ParchiPe',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: !s.langChosen
          ? const LanguageScreen()
          : s.shop == null
              ? const LoginScreen()
              : const Shell(),
    );
  }
}
