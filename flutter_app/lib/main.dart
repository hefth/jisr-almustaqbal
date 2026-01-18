import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/auth/token_storage.dart';
import 'core/network/api_client.dart';
import 'features/auth/login_page.dart';
import 'features/auth/register_page.dart';
import 'features/student/student_shell.dart';
import 'features/university/university_shell.dart';
import 'features/company/company_shell.dart';
import 'features/admin/admin_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = const TokenStorage();
  final api = ApiClient(baseUrl: const String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:4000'), tokens: tokens);
  await api.init();

  runApp(MyApp(tokens: tokens, api: api));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.tokens, required this.api});
  final TokenStorage tokens;
  final ApiClient api;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    router = GoRouter(
      initialLocation: '/login',
      redirect: (context, state) async {
        final access = await widget.tokens.getAccessToken();
        final role = await widget.tokens.getRole();

        final goingLogin = state.matchedLocation == '/login';
        final authed = access != null && access.isNotEmpty;

        if (!authed && !goingLogin) return '/login';
        if (authed && goingLogin) {
          return _homeForRole(role);
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, _) => LoginPage(api: widget.api, tokens: widget.tokens),
        ),
        GoRoute(
          path: '/register',
          builder: (context, _) => RegisterPage(api: widget.api, tokens: widget.tokens),
        ),
        GoRoute(
          path: '/student',
          builder: (context, _) => StudentShell(api: widget.api, tokens: widget.tokens),
        ),
        GoRoute(
          path: '/university',
          builder: (context, _) => UniversityShell(api: widget.api, tokens: widget.tokens),
        ),
        GoRoute(
          path: '/company',
          builder: (context, _) => CompanyShell(api: widget.api, tokens: widget.tokens),
        ),
        GoRoute(
          path: '/admin',
          builder: (context, _) => AdminShell(api: widget.api, tokens: widget.tokens),
        ),
      ],
    );
  }

  String _homeForRole(String? role) {
    switch (role) {
      case 'STUDENT':
        return '/student';
      case 'UNIVERSITY':
        return '/university';
      case 'COMPANY':
        return '/company';
      case 'ADMIN':
        return '/admin';
      default:
        return '/login';
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Jisr Almustaqbal',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: null,
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}
