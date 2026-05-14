# Layouts

## `lib/app.dart`

Root app shell. Defines `MaterialApp`, Material 3 theme, and routes directly to `HomeScreen`.

```dart
import 'package:flutter/material.dart';
import 'package:hearport/constants/app_constants.dart';
import 'package:hearport/screens/home_screen.dart';

class HearportApp extends StatelessWidget {
  const HearportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hearport',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.shell,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.active,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.shell,
          foregroundColor: AppColors.ink,
          centerTitle: false,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: AppColors.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
```
