import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/mock_auth_repository.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'core/supabase_config.dart'; 

import 'features/auth/presentation/auth_cubit.dart';
import 'features/auth/presentation/auth_state.dart';
import 'features/auth/presentation/login_page.dart';

import 'features/reports/data/demo_reports_repository.dart';
import 'features/reports/presentation/reports_bloc.dart';
import 'features/reports/presentation/reports_event.dart';
import 'preview_integrated/preview_app_integrated.dart';
import 'preview/preview_theme.dart';
import 'preview/app_appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await AppAppearance.restore();

  if (SupabaseConfig.isConfigured) {
    await SupabaseConfig.initialize();
  }

  runApp(
    BlocProvider(
      create: (_) {
        final repository = SupabaseConfig.isConfigured 
            ? SupabaseAuthRepository() 
            : MockAuthRepository();
        
        final cubit = AuthCubit(repository);
        
        if (SupabaseConfig.isConfigured) {
          cubit.checkSession();
        }
        return cubit;
      },
      child: const AuthDashboardPreview(),
    ),
  );
}

class AuthDashboardPreview extends StatelessWidget {
  const AuthDashboardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          if (state.role == 'student') {
            return BlocProvider(
              create: (_) =>
                  ReportsBloc(DemoReportsRepository())
                    ..add(const ReportsRequested()),
              child: CampusSafetyIntegratedPreviewApp(
                onSignOut: () => context.read<AuthCubit>().signOut(),
              ),
            );
          }

          return MaterialApp(
            theme: buildPreviewTheme(dark: false),
            darkTheme: buildPreviewTheme(dark: true),
            themeMode: AppAppearance.isDark ? ThemeMode.dark : ThemeMode.light,
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Admin dashboard is not integrated yet.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<AuthCubit>().signOut(),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return MaterialApp(
          theme: buildPreviewTheme(dark: false),
          darkTheme: buildPreviewTheme(dark: true),
          themeMode: AppAppearance.isDark ? ThemeMode.dark : ThemeMode.light,
          debugShowCheckedModeBanner: false,
          title: 'Campus Safety Reporter',
          home: const LoginPage(demoMode: false),
        );
      },
    );
  }
}