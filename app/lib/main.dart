import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/app.dart';
import 'app/bindings/app_bindings.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Firebase must start before AppBindings creates FirebaseAuthService.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppBindings.register();
  runApp(const MediTrackApp());
}
