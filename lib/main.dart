import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_colours.dart';
import 'providers/booking_provider.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/admin/admin_navigation_screen.dart';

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

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<Widget> _getDestinationScreen(String userId) async {
    const adminUserTypeId = '2d8f2149-ebc6-4f37-8779-fa989d3b71f9';

    try {
      final response = await Supabase.instance.client
          .from('tblUser')
          .select('UserTypeID')
          .eq('UserID', userId)
          .maybeSingle();

      if (response != null && response['UserTypeID'] == adminUserTypeId) {
        return const AdminNavigationScreen();
      }
    } catch (e) {
      debugPrint('Error fetching user role: $e');
    }
    return const MainNavigationScreen();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session;

        // A password-reset link signs the user in with a recovery
        // session. Send them to the reset screen instead of home,
        // so they can actually set a new password.
        if (snapshot.data?.event == AuthChangeEvent.passwordRecovery) {
          return const ResetPasswordScreen();
        }

        if (session != null) {
          return FutureBuilder<Widget>(
            future: _getDestinationScreen(session.user.id),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryOrange,
                    ),
                  ),
                );
              }
              return roleSnapshot.data ?? const MainNavigationScreen();
            },
          );
        }

        return const SplashScreen();
      },
    );
  }
}