import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sport_rental_ai/main.dart';
import 'package:sport_rental_ai/models/rental_booking.dart';
import 'package:sport_rental_ai/models/sport_item.dart';
import 'package:sport_rental_ai/services/auth_service.dart';
import 'package:sport_rental_ai/services/location_places_service.dart';
import 'package:sport_rental_ai/services/news_service.dart';
import 'package:sport_rental_ai/services/open_ai_service.dart';
import 'package:sport_rental_ai/services/rental_service.dart';

class _FakeRentalService implements RentalService {
  _FakeRentalService(List<RentalBooking> initial) : _bookings = [...initial];

  final List<RentalBooking> _bookings;
  final _userController = StreamController<List<RentalBooking>>.broadcast();
  final _allController = StreamController<List<RentalBooking>>.broadcast();

  void _emit(String userId) {
    _userController.add(
      _bookings.where((b) => b.userId == userId).toList().reversed.toList(),
    );
    _allController.add(List.unmodifiable(_bookings));
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx != -1) {
      final old = _bookings[idx];
      _bookings[idx] = RentalBooking(
        id: old.id,
        userId: old.userId,
        sportName: old.sportName,
        itemName: old.itemName,
        location: old.location,
        venueUrl: old.venueUrl,
        bookingDateMillis: old.bookingDateMillis,
        bookingDateStr: old.bookingDateStr,
        dailyRate: old.dailyRate,
        totalPrice: old.totalPrice,
        timestamp: old.timestamp,
        status: 'cancelled',
      );
      _emit(old.userId);
    }
  }

  @override
  Future<void> createBooking({
    required String userId,
    required SportItem sport,
    required String location,
    required String venueUrl,
    required int bookingDateMillis,
    required String bookingDateStr,
  }) async {
    _bookings.add(
      RentalBooking(
        id: 'booking-${_bookings.length + 1}',
        userId: userId,
        sportName: sport.name,
        itemName: sport.name,
        location: location,
        venueUrl: venueUrl,
        bookingDateMillis: bookingDateMillis,
        bookingDateStr: bookingDateStr,
        dailyRate: sport.hourlyRate,
        totalPrice: sport.hourlyRate,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        status: 'active',
      ),
    );
    _emit(userId);
  }

  @override
  Future<bool> isVenueBookedOnDate(String location, String dateStr) async {
    return _bookings.any(
      (b) => !b.isCancelled && b.location == location && b.bookingDateStr == dateStr,
    );
  }

  @override
  Stream<List<RentalBooking>> watchAllBookings() async* {
    yield List.unmodifiable(_bookings);
    yield* _allController.stream;
  }

  @override
  Stream<List<RentalBooking>> watchUserBookings(String userId) async* {
    yield _bookings.where((b) => b.userId == userId).toList().reversed.toList();
    yield* _userController.stream;
  }
}

class _FakeOpenAiService extends OpenAiService {
  @override
  Future<String> fetchSafetyGuidelines(String sportName) async =>
      '🤖 Safety & Warm-Up Guidelines ($sportName):\n• Stretch before play.';

  @override
  Future<String> fetchVenueAdvice({
    required String sport,
    required String location,
    required String dateStr,
  }) async =>
      '🤖 AI Advice: Have fun at $location!';

  @override
  Future<String> sendCoachChat(List<Map<String, String>> messages) async =>
      'Keep your racket up and watch the shuttle.';
}

class _FakeNewsService extends NewsService {
  @override
  Future<String> fetchGoogleNewsForSport(String sportName) async =>
      '📰 Live Google News: Championship opens this week.';
}

void main() {
  test('cleanMarkdown strips headings, bold, and italics', () {
    expect(
      cleanMarkdown('## Title\n**Warm up** and *stretch*'),
      'Title\nWarm up and stretch',
    );
  });

  testWidgets('Login, drawer navigation, bookings, admin, and AI coach flow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final rentalService = _FakeRentalService([
      const RentalBooking(
        id: 'b1',
        userId: 'aslam',
        sportName: 'Badminton 🏸',
        itemName: 'Badminton 🏸',
        location: 'UPM Sports Complex',
        venueUrl: '',
        bookingDateMillis: 1700000000000,
        bookingDateStr: '28 Nov 2026',
        dailyRate: 20,
        totalPrice: 20,
        timestamp: 1700000000000,
        status: 'active',
      ),
    ]);

    await tester.pumpWidget(
      SportRentalApp(
        initialUsername: null,
        authService: AuthService(),
        rentalService: rentalService,
        openAiService: _FakeOpenAiService(),
        newsService: _FakeNewsService(),
        locationService: LocationPlacesService(),
        autoFetchInsights: false,
      ),
    );

    expect(find.text('SPORTRENTAL AI'), findsOneWidget);

    // Empty login shows validation snackbar
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    expect(find.text('Please enter your username'), findsOneWidget);

    // Valid login transitions to Book Venues
    await tester.enterText(find.byType(TextField), 'Aslam');
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    // Let the welcome snackbar dismiss so it doesn't cover bottom buttons later
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Book Venues'), findsOneWidget);
    expect(find.text('SPORTRENTAL AI VENUE RESERVATION'), findsOneWidget);

    // Open drawer and check profile header + navigate to My Bookings
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('aslam@sportrental.com'), findsOneWidget);

    await tester.tap(find.text('My Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('You have 1 venue reservations.'), findsOneWidget);
    expect(find.textContaining('UPM Sports Complex'), findsOneWidget);

    // Navigate to Venue Admin and unlock dashboard
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Venue Admin'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ENTER ADMIN DASHBOARD 🚀'));
    await tester.pumpAndSettle();
    expect(find.text('Total Venue Reservations: 1'), findsOneWidget);
    expect(find.text('Currently Active Court Bookings: 1'), findsOneWidget);

    // Navigate to AI Coach & News and send a question
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI Coach & News'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Query AI Core...'),
      'Any serve tips?',
    );
    await tester.tap(find.text('Transmit'));
    await tester.pumpAndSettle();
    expect(
      find.text('Keep your racket up and watch the shuttle.'),
      findsOneWidget,
    );
  });
}
