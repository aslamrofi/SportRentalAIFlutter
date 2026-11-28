import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/sport_item.dart';
import '../models/venue.dart';
import '../services/location_places_service.dart';
import '../services/news_service.dart';
import '../services/open_ai_service.dart';
import '../services/rental_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sport_dropdown.dart';

/// Venue booking, nearby GPS/Places discovery, live AI safety tips & sports news.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.username,
    required this.rentalService,
    required this.openAiService,
    required this.newsService,
    required this.locationService,
    this.autoFetchInsights = true,
  });

  final String username;
  final RentalService rentalService;
  final OpenAiService openAiService;
  final NewsService newsService;
  final LocationPlacesService locationService;
  final bool autoFetchInsights;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SportItem _selectedSport = kSportsList.first;
  String? _selectedLocation;
  String? _selectedVenueUrl;
  DateTime? _bookingDate;

  String _currentLocationText =
      '📍 Current Location: Tap button below to detect';
  String _findVenueButtonText = 'Find Venues Near Me (5 km)';
  bool _isSearchingVenues = false;
  bool _isConfirming = false;

  String _safetyGuidelinesText =
      '🤖 Select a sport or tap button above to load safety guidelines...';
  String _sportsNewsText = '📰 Loading current week sports news...';
  String? _aiOpinionText;

  @override
  void initState() {
    super.initState();
    if (widget.autoFetchInsights) {
      _fetchLiveOpenAiSafetyAndNews(_selectedSport.name);
    }
  }

  Future<void> _fetchLiveOpenAiSafetyAndNews(String sportName) async {
    setState(() {
      _safetyGuidelinesText =
          '🤖 Loading safety guidelines for $sportName...';
      _sportsNewsText = '📰 Loading live Google News for $sportName...';
    });

    final results = await Future.wait([
      widget.openAiService.fetchSafetyGuidelines(sportName),
      widget.newsService.fetchGoogleNewsForSport(sportName),
    ]);

    if (!mounted) return;
    setState(() {
      _safetyGuidelinesText = results[0];
      _sportsNewsText = results[1];
    });
  }

  Future<void> _locateNearestVenues() async {
    if (_isSearchingVenues) return;

    setState(() {
      _isSearchingVenues = true;
      _findVenueButtonText = '📡 Locking GPS coordinates...';
    });

    try {
      final result =
          await widget.locationService.findNearbyVenues(_selectedSport);
      if (!mounted) return;

      setState(() {
        _currentLocationText = '📍 Your Location:\n${result.locationLabel}';
        _findVenueButtonText =
            "🔍 Searching '${_selectedSport.cleanName} court' (5 km)...";
      });

      if (result.venues.isEmpty) {
        _showSnack(
          'No live ${_selectedSport.cleanName} venues found within 5 km of your location.',
          long: true,
        );
        setState(() {
          _findVenueButtonText = 'Find Venues Near Me (5 km)';
          _isSearchingVenues = false;
        });
        return;
      }

      setState(() => _isSearchingVenues = false);
      await _showVenuesDialog(result.venues);
    } on LocationException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, long: true);
      setState(() {
        _findVenueButtonText = 'Find Venues Near Me (5 km)';
        _isSearchingVenues = false;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to search nearby venues: $e', long: true);
      setState(() {
        _findVenueButtonText = 'Find Venues Near Me (5 km)';
        _isSearchingVenues = false;
      });
    }
  }

  Future<void> _showVenuesDialog(List<Venue> venues) async {
    final chosen = await showDialog<Venue>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Available Venues for ${_selectedSport.name}'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: venues.length,
              separatorBuilder: (_, _) =>
                  const Divider(color: AppTheme.cyanBorder, height: 1),
              itemBuilder: (context, index) {
                final venue = venues[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text(
                    venue.formattedLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppTheme.cyan,
                  ),
                  onTap: () => Navigator.of(context).pop(venue),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (chosen != null) {
      setState(() {
        _selectedLocation = chosen.name;
        _selectedVenueUrl = chosen.url;
        _findVenueButtonText = '📍 ${chosen.name}';
      });
    } else if (_selectedLocation == null) {
      setState(() {
        _findVenueButtonText = 'Find Venues Near Me (5 km)';
      });
    }
  }

  Future<void> _pickBookingDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _bookingDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      helpText: 'Select Booking Date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.cyan,
              onPrimary: AppTheme.background,
              surface: AppTheme.card,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _bookingDate = picked);
    }
  }

  Future<void> _confirmReservation() async {
    if (_bookingDate == null || _selectedLocation == null) {
      _showSnack('Please select a sport, location, and date');
      return;
    }

    setState(() => _isConfirming = true);
    final dateStr = DateFormat('dd MMM yyyy').format(_bookingDate!);

    try {
      final isDoubleBooked = await widget.rentalService.isVenueBookedOnDate(
        _selectedLocation!,
        dateStr,
      );

      if (!mounted) return;

      if (isDoubleBooked) {
        setState(() => _isConfirming = false);
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('⚠️ Venue Already Reserved!'),
            content: Text(
              'Sorry! $_selectedLocation is already reserved for $dateStr. Please choose another date or venue.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }

      final savedSport = _selectedSport;
      final savedLocation = _selectedLocation!;
      final savedVenueUrl = _selectedVenueUrl ?? '';
      final savedDateMillis = _bookingDate!.millisecondsSinceEpoch;

      await widget.rentalService.createBooking(
        userId: widget.username,
        sport: savedSport,
        location: savedLocation,
        venueUrl: savedVenueUrl,
        bookingDateMillis: savedDateMillis,
        bookingDateStr: dateStr,
      );

      if (!mounted) return;
      _showSnack('🎉 Reservation Confirmed Successfully!', long: true);

      setState(() {
        _isConfirming = false;
        _selectedLocation = null;
        _selectedVenueUrl = null;
        _bookingDate = null;
        _findVenueButtonText = 'Find Venues Near Me (5 km)';
        _aiOpinionText = '🤖 AI Venue Assistant: Analyzing booking...';
      });

      final advice = await widget.openAiService.fetchVenueAdvice(
        sport: savedSport.name,
        location: savedLocation,
        dateStr: dateStr,
      );

      if (!mounted) return;
      setState(() => _aiOpinionText = advice);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConfirming = false);
      _showSnack('Error checking availability: $e');
    }
  }

  Future<void> _openVenueWebsite() async {
    final rawUrl = _selectedVenueUrl;
    if (rawUrl == null || rawUrl.isEmpty) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showSnack(String message, {bool long = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: long ? 4 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = _bookingDate == null
        ? 'No booking date selected'
        : 'Date: ${DateFormat('dd MMM yyyy').format(_bookingDate!)}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // VENUE BOOKING CARD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: AppTheme.neonCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'SPORTRENTAL AI VENUE RESERVATION',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.9,
                    color: AppTheme.cyan,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  '1. Select Sport Category',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                SportDropdown<SportItem>(
                  value: _selectedSport,
                  items: kSportsList,
                  labelBuilder: (s) => s.name,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedSport = value;
                      _findVenueButtonText = 'Find Venues Near Me (5 km)';
                      _selectedLocation = null;
                      _selectedVenueUrl = null;
                      _aiOpinionText = null;
                    });
                    _fetchLiveOpenAiSafetyAndNews(value.name);
                  },
                ),
                const SizedBox(height: 20),
                const Text(
                  '2. Locate Nearest Sports Venue (5 km)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _currentLocationText,
                  style: const TextStyle(
                    color: AppTheme.cyan,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: _isSearchingVenues ? null : _locateNearestVenues,
                    icon: const Icon(Icons.map_outlined, color: AppTheme.cyan),
                    label: Text(
                      _findVenueButtonText,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.cyan),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                if (_selectedVenueUrl != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _openVenueWebsite,
                      child: const Text(
                        '🌐 Visit Official Website',
                        style: TextStyle(
                          color: AppTheme.purple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  '3. Select Booking Date',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: _pickBookingDate,
                    icon: const Icon(Icons.today, color: AppTheme.cyan),
                    label: const Text(
                      'Select Booking Date',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.cyan),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formattedDate,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.mutedGrey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _isConfirming ? null : _confirmReservation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.cyan,
                      foregroundColor: AppTheme.background,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isConfirming
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppTheme.background,
                            ),
                          )
                        : const Text(
                            'CONFIRM RESERVATION',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),

          // LIVE OPENAI INSIGHTS & NEWS CARD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: AppTheme.neonCardDecoration(
              borderColor: AppTheme.purpleBorder,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'LIVE SPORT INSIGHTS & NEWS',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.9,
                    color: AppTheme.purple,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () =>
                        _fetchLiveOpenAiSafetyAndNews(_selectedSport.name),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.purpleButton,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      '🔄 REFRESH LIVE SPORT INSIGHTS',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _safetyGuidelinesText,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _sportsNewsText,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppTheme.cyan,
                    height: 1.4,
                  ),
                ),
                if (_aiOpinionText != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _aiOpinionText!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.cyan,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
