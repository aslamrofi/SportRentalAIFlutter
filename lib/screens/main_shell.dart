import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/location_places_service.dart';
import '../services/news_service.dart';
import '../services/open_ai_service.dart';
import '../services/rental_service.dart';
import '../theme/app_theme.dart';
import 'admin_screen.dart';
import 'advice_screen.dart';
import 'bookings_screen.dart';
import 'home_screen.dart';

enum _NavSection { home, bookings, admin, advice }

/// Drawer shell matching `MainActivity` + `activity_main_drawer.xml`.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.username,
    required this.authService,
    required this.rentalService,
    required this.openAiService,
    required this.newsService,
    required this.locationService,
    required this.onLoggedOut,
    this.autoFetchInsights = true,
  });

  final String username;
  final AuthService authService;
  final RentalService rentalService;
  final OpenAiService openAiService;
  final NewsService newsService;
  final LocationPlacesService locationService;
  final VoidCallback onLoggedOut;
  final bool autoFetchInsights;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  _NavSection _currentSection = _NavSection.home;

  String get _currentTitle {
    switch (_currentSection) {
      case _NavSection.home:
        return 'Book Venues';
      case _NavSection.bookings:
        return 'My Bookings';
      case _NavSection.admin:
        return 'Admin Dashboard';
      case _NavSection.advice:
        return 'Coach & Rules';
    }
  }

  void _selectSection(_NavSection section) {
    Navigator.of(context).pop();
    setState(() => _currentSection = section);
  }

  Future<void> _handleLogout() async {
    Navigator.of(context).pop();
    await widget.authService.logout();
    if (!mounted) return;
    widget.onLoggedOut();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = AuthService.formatDisplayName(widget.username);
    final email = AuthService.formatEmail(widget.username);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_currentTitle),
        backgroundColor: AppTheme.background,
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        backgroundColor: AppTheme.card,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 200),
              color: AppTheme.card,
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.cyan, width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: const TextStyle(
                      color: AppTheme.cyan,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppTheme.cyanBorder, height: 1),
            _DrawerItem(
              icon: Icons.camera_alt_outlined,
              label: 'Book Venues',
              selected: _currentSection == _NavSection.home,
              onTap: () => _selectSection(_NavSection.home),
            ),
            _DrawerItem(
              icon: Icons.album_outlined,
              label: 'My Bookings',
              selected: _currentSection == _NavSection.bookings,
              onTap: () => _selectSection(_NavSection.bookings),
            ),
            _DrawerItem(
              icon: Icons.manage_accounts_outlined,
              label: 'Venue Admin',
              selected: _currentSection == _NavSection.admin,
              onTap: () => _selectSection(_NavSection.admin),
            ),
            _DrawerItem(
              icon: Icons.help_outline,
              label: 'AI Coach & News',
              selected: _currentSection == _NavSection.advice,
              onTap: () => _selectSection(_NavSection.advice),
            ),
            const Divider(color: AppTheme.cyanBorder),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Account',
                style: TextStyle(
                  color: AppTheme.subtitleGrey,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _DrawerItem(
              icon: Icons.power_settings_new,
              label: 'Logout',
              selected: false,
              onTap: _handleLogout,
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentSection.index,
        children: [
          HomeScreen(
            username: widget.username,
            rentalService: widget.rentalService,
            openAiService: widget.openAiService,
            newsService: widget.newsService,
            locationService: widget.locationService,
            autoFetchInsights: widget.autoFetchInsights,
          ),
          BookingsScreen(
            username: widget.username,
            rentalService: widget.rentalService,
          ),
          AdminScreen(rentalService: widget.rentalService),
          AdviceScreen(openAiService: widget.openAiService),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: selected ? AppTheme.cyan : Colors.white),
      title: Text(
        label,
        style: TextStyle(
          color: selected ? AppTheme.cyan : Colors.white,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: selected,
      selectedTileColor: AppTheme.cyanBorder,
      onTap: onTap,
    );
  }
}
