import 'package:go_router/go_router.dart';
import 'package:random_picker/features/pickers/presentation/screens/categories_screen.dart';
import 'package:random_picker/features/pickers/presentation/screens/home_screen.dart';
import 'package:random_picker/features/pickers/presentation/screens/picker_detail_screen.dart';

/// Route paths used throughout the app.
abstract final class AppRoutes {
  static const String home = '/';
  static const String pickerDetail = '/picker/:id';
  static const String categories = '/categories';

  static String pickerDetailPath(int id) => '/picker/$id';
}

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.categories,
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: AppRoutes.pickerDetail,
      builder: (context, state) => PickerDetailScreen(
        pickerId: int.parse(state.pathParameters['id']!),
      ),
    ),
  ],
);
