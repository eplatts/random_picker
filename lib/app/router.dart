import 'package:go_router/go_router.dart';
import 'package:random_picker/features/pickers/presentation/screens/home_screen.dart';

/// Route paths used throughout the app.
abstract final class AppRoutes {
  static const String home = '/';
}

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
  ],
);
