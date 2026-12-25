import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/app_config.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/contacts/data/contact_model.dart';
import '../../features/contacts/presentation/screens/add_contact_screen.dart';
import '../../features/contacts/presentation/screens/contact_detail_screen.dart';
import '../../features/contacts/presentation/screens/dashboard_screen.dart';
import '../../features/contacts/presentation/screens/edit_contact_screen.dart';
import '../../features/contacts/presentation/screens/search_contact_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthStatus>(
      authControllerProvider.select((s) => s.status),
      (_, _) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final loc = state.matchedLocation;

      if (AppConfig.isDemoMode && loc == '/register') {
        return '/login';
      }

      if (status == AuthStatus.initializing) {
        return loc == '/splash' ? null : '/splash';
      }

      if (status == AuthStatus.unauthenticated) {
        final isAuthRoute = loc == '/login' || loc == '/register';
        return isAuthRoute ? null : '/login';
      }

      if (status == AuthStatus.authenticated) {
        if (loc == '/splash' || loc == '/login' || loc == '/register') {
          return '/dashboard';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (_, _) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (_, _) => const SearchContactScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/contacts/add',
        builder: (_, _) => const AddContactScreen(),
      ),
      GoRoute(
        path: '/contacts/:id',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return ContactDetailScreen(contactId: id);
        },
      ),
      GoRoute(
        path: '/contacts/:id/edit',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra;
          return EditContactScreen(
            contactId: id,
            initialContact: extra is ContactModel ? extra : null,
          );
        },
      ),
    ],
  );
});
