import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_colours.dart';
import 'providers/booking_provider.dart';
import 'screens/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://pouiyfsuoedfwyqysmqy.supabase.co',
    publishableKey: 'sb_publishable_R7eN8lUM56AcVl_fvdUM5Q_KB_ezAr3',
  );

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => BookingProvider())],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'April Farm',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        // Back arrows everywhere (customer + admin): soft orange on the
        // dark background, never the default black that blends in.
        // Screens with an explicit leading arrow use the same colour;
        // the horse photo header keeps a white arrow over the image.
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.cream,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.orangeSoft),
          actionsIconTheme: IconThemeData(color: AppColors.orangeSoft),
          titleTextStyle: TextStyle(
            color: AppColors.cream,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

