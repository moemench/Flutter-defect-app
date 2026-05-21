import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_data.dart';
import 'core/app_ui.dart';
import 'screens/auth_screens.dart';
import 'screens/data_screens.dart';
import 'screens/home_capture_screens.dart';
import 'screens/photo_review_screen.dart';
import 'widgets/app_widgets.dart';

class AgcNewApp extends StatelessWidget {
  const AgcNewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ComponentProvider()),
        ChangeNotifierProvider(create: (_) => DraftProvider()),
        ChangeNotifierProvider(create: (_) => PhotoProvider()),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: _generateRoute,
      ),
    );
  }

  Route<dynamic> _generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _buildRoute(const SplashScreen(), settings);
      case AppRoutes.login:
        return _buildRoute(const LoginScreen(), settings);
      case AppRoutes.subscription:
        return _buildRoute(const SubscriptionScreen(), settings);
      case AppRoutes.verifyEmail:
        return _buildRoute(const VerifyEmailScreen(), settings);
      case AppRoutes.home:
        return _buildRoute(const AuthGate(child: HomeScreen()), settings);
      case AppRoutes.capture:
        return _buildRoute(const AuthGate(child: CaptureScreen()), settings);
      case AppRoutes.review:
        final args = settings.arguments as Map<String, dynamic>;
        return _buildRoute(
          AuthGate(
            child: PhotoReviewScreen(
              photoPath: args['photoPath'] as String,
              draftId: args['draftId'] as String?,
            ),
          ),
          settings,
        );
      case AppRoutes.brouillon:
        return _buildRoute(const AuthGate(child: BrouillonScreen()), settings);
      case AppRoutes.createComponent:
        return _buildRoute(const AuthGate(child: CreateComponentScreen()), settings);
      case AppRoutes.takenPhotos:
        return _buildRoute(const AuthGate(child: TakenPhotosScreen()), settings);
      default:
        return _buildRoute(const SplashScreen(), settings);
    }
  }

  PageRouteBuilder<dynamic> _buildRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final tween = Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeInOutCubic));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: const Duration(milliseconds: 260),
    );
  }
}
