import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'db.dart';
import 'i18n.dart';
import 'models.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'ui_scale.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Reads the project settings from android/app/google-services.json
  // (see docs/FIREBASE.md). Firestore keeps an offline cache by default.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    _firebaseError = e;
  }
  var lang = AppLang.fil;
  double? uiScale; // null = automatic
  try {
    lang = await AppDb.instance.loadLanguage();
    uiScale = await AppDb.instance.loadUiScale();
  } catch (_) {
    // The gate below shows any database problem; start with the defaults.
  }
  final langCtl = LangController(lang);
  langCtl.addListener(() {
    AppDb.instance.saveLanguage(langCtl.value).catchError((_) {});
  });
  final scaleCtl = ScaleController(uiScale);
  scaleCtl.addListener(() {
    AppDb.instance.saveUiScale(scaleCtl.value).catchError((_) {});
  });
  runApp(TeachMeApp(lang: langCtl, scale: scaleCtl));
}

/// Set when Firebase could not start (e.g. google-services.json missing).
Object? _firebaseError;

class TeachMeApp extends StatelessWidget {
  final LangController lang;
  final ScaleController scale;
  const TeachMeApp({super.key, required this.lang, required this.scale});

  @override
  Widget build(BuildContext context) {
    return LangScope(
      controller: lang,
      child: MaterialApp(
        title: 'TeachMe',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (context, child) =>
            UiScaler(controller: scale, child: child!),
        home: const _Gate(),
      ),
    );
  }
}

/// Decides the first screen: signed-in user -> Home, otherwise -> Login.
class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  late final Future<AppUser?> _future = _firebaseError != null
      ? Future.error(_firebaseError!)
      : AppDb.instance.currentUser();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                L.of(context).t(
                      'May problema sa pagbukas: ${snap.error}',
                      'There was a problem opening the app: ${snap.error}',
                    ),
              ),
            ),
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        return user == null ? const AuthScreen() : HomeScreen(user: user);
      },
    );
  }
}
