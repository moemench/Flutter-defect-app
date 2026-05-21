import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!DefaultFirebaseOptions.isConfigured) {
    throw StateError(
      'Firebase is not configured yet.\n'
      'Create the FixTrack Firebase project and run:\n'
      '  cd new_app\n'
      '  flutterfire configure\n'
      'See FIREBASE_SETUP.md for details.',
    );
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AgcNewApp());
}
