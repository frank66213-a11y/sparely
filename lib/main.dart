import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';

/// Debug builds run entirely against the local Firebase Emulator
/// Suite (`firebase emulators:start` on the dev machine). Firebase's
/// Android plugins auto-rewrite the literal strings "127.0.0.1" and
/// "localhost" to "10.0.2.2" (the AVD-only host alias), which breaks
/// physical devices even behind `adb reverse` — so physical testing
/// must use the dev machine's real LAN IP instead. Release builds
/// talk to the real sparely-app-2630 project.
const _useEmulators = kDebugMode;
const _emulatorHost = '192.168.1.207';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (_useEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
    FirebaseFunctions.instance.useFunctionsEmulator(_emulatorHost, 5001);
  }
  runApp(const SparelyApp());
}

class SparelyApp extends StatelessWidget {
  const SparelyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sparely',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
