import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const ConsortiumApp());
}

class ConsortiumApp extends StatelessWidget {
  const ConsortiumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Consortium',
      home: const LoginScreen(),
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: lightBackground,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
