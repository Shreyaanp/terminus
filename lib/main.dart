import 'package:flutter/material.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'theme/app_theme.dart';
import 'widgets/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FlutterGemma.initialize(maxDownloadRetries: 3);
  runApp(const TerminusApp());
}

class TerminusApp extends StatelessWidget {
  const TerminusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Terminus',
      debugShowCheckedModeBanner: false,
      theme: terminusTheme(),
      home: const SplashScreen(),
    );
  }
}
