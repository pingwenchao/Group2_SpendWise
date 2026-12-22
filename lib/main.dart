import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  String? statusNote;

  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    firebaseReady = false;
    statusNote =
        'Running offline because Firebase config is not present on this build.';
    debugPrint('SpendWise Firebase init fallback: $e');
  }

  runApp(
    SpendWiseApp(
      firebaseReady: firebaseReady,
      firebaseStatusNote: statusNote,
    ),
  );
}
