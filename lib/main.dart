import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/location_places_service.dart';
import 'services/news_service.dart';
import 'services/open_ai_service.dart';
import 'services/rental_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await Firebase.initializeApp(options: AppConfig.androidFirebaseOptions);

  final authService = AuthService();
  final savedUsername = await authService.getSavedUsername();

  runApp(
    SportRentalApp(
      initialUsername: savedUsername,
      authService: authService,
      rentalService: FirebaseRentalService(),
      openAiService: OpenAiService(),
      newsService: NewsService(),
      locationService: LocationPlacesService(),
    ),
  );
}

class SportRentalApp extends StatefulWidget {
  const SportRentalApp({
    super.key,
    required this.initialUsername,
    required this.authService,
    required this.rentalService,
    required this.openAiService,
    required this.newsService,
    required this.locationService,
    this.autoFetchInsights = true,
  });

  final String? initialUsername;
  final AuthService authService;
  final RentalService rentalService;
  final OpenAiService openAiService;
  final NewsService newsService;
  final LocationPlacesService locationService;
  final bool autoFetchInsights;

  @override
  State<SportRentalApp> createState() => _SportRentalAppState();
}

class _SportRentalAppState extends State<SportRentalApp> {
  late String? _username = widget.initialUsername;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SportRental AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _username == null
          ? LoginScreen(
              authService: widget.authService,
              onLoggedIn: (user) => setState(() => _username = user),
            )
          : MainShell(
              username: _username!,
              authService: widget.authService,
              rentalService: widget.rentalService,
              openAiService: widget.openAiService,
              newsService: widget.newsService,
              locationService: widget.locationService,
              autoFetchInsights: widget.autoFetchInsights,
              onLoggedOut: () => setState(() => _username = null),
            ),
    );
  }
}
