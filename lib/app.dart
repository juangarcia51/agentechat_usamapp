import 'package:flutter/material.dart';

import 'pantallas/asistente_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  static const semilla = Color(0xFFDE1D7D); // magenta

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cuentas Cabales',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: semilla),
        scaffoldBackgroundColor: const Color(0xFFFFF7FB),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: semilla, brightness: Brightness.dark),
      ),
      home: const AsistenteScreen(),
    );
  }
}
