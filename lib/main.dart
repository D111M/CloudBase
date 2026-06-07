import 'package:firebase_core/firebase_core.dart';
import 'package:project_with_api/firebase_options.dart';
import 'package:project_with_api/reps/pages/log_page.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(MainApp());
}

class MainApp extends StatelessWidget {
  MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: logPage(),
    );
  }
}