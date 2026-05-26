import 'package:flutter/material.dart';

import 'services/debt_storage_service.dart';
import 'screens/debt_list_screen.dart';

void main() {
  runApp(const UtangMoApp());
}

class UtangMoApp extends StatelessWidget {
  const UtangMoApp({super.key, this.storageService});

  final DebtStorageService? storageService;

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF176B5D);
    const backgroundColor = Color(0xFFF7F7F2);
    const textColor = Color(0xFF19302E);

    return MaterialApp(
      title: 'UtangMo!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: const Color(0xFFF0B429),
          tertiary: const Color(0xFFE76F51),
          surface: const Color(0xFFFFFCF6),
        ),
        scaffoldBackgroundColor: backgroundColor,
        appBarTheme: const AppBarTheme(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE1E5DC)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: primaryColor, width: 2),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: textColor,
          contentTextStyle: TextStyle(color: Colors.white),
        ),
      ),
      home: DebtListScreen(storageService: storageService),
    );
  }
}
