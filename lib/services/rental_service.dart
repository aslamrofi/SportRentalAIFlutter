import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../config/app_config.dart';
import '../models/rental_booking.dart';
import '../models/sport_item.dart';

/// Abstraction for `rentals/` storage so screens remain decoupled and testable.
abstract class RentalService {
  Future<bool> isVenueBookedOnDate(String location, String dateStr);

  Future<void> createBooking({
    required String userId,
    required SportItem sport,
    required String location,
    required String venueUrl,
    required int bookingDateMillis,
    required String bookingDateStr,
  });

  Stream<List<RentalBooking>> watchUserBookings(String userId);

  Stream<List<RentalBooking>> watchAllBookings();

  Future<void> cancelBooking(String bookingId);
}

/// Firebase Realtime Database implementation targeting the legacy `sportrental-ai` RTDB.
class FirebaseRentalService implements RentalService {
  FirebaseRentalService({DatabaseReference? rentalsRef})
      : _rentalsRef = rentalsRef ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: AppConfig.firebaseDatabaseUrl,
            ).ref('rentals');

  final DatabaseReference _rentalsRef;

  @override
  Future<bool> isVenueBookedOnDate(String location, String dateStr) async {
    final event = await _rentalsRef.once();
    final raw = event.snapshot.value;
    if (raw is! Map) return false;

    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final status = value['status']?.toString().toLowerCase() ?? '';
      if (status == 'cancelled') continue;

      final loc = value['location']?.toString();
      final date = value['bookingDateStr']?.toString();
      if (loc == location && date == dateStr) {
        return true;
      }
    }
    return false;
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
    final newRef = _rentalsRef.push();
    await newRef.set({
      'userId': userId,
      'sportName': sport.name,
      'itemName': sport.name,
      'location': location,
      'venueUrl': venueUrl,
      'bookingDateMillis': bookingDateMillis,
      'bookingDateStr': bookingDateStr,
      'dailyRate': sport.hourlyRate,
      'totalPrice': sport.hourlyRate,
      'timestamp': ServerValue.timestamp,
      'status': 'active',
    });
  }

  @override
  Stream<List<RentalBooking>> watchUserBookings(String userId) {
    final query = _rentalsRef.orderByChild('userId').equalTo(userId);
    return query.onValue.map((event) => _parseBookings(event.snapshot, reverse: true));
  }

  @override
  Stream<List<RentalBooking>> watchAllBookings() {
    return _rentalsRef.onValue.map((event) => _parseBookings(event.snapshot));
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    await _rentalsRef.child(bookingId).child('status').set('cancelled');
  }

  List<RentalBooking> _parseBookings(
    DataSnapshot snapshot, {
    bool reverse = false,
  }) {
    final items = <RentalBooking>[];
    for (final child in snapshot.children) {
      final key = child.key;
      final value = child.value;
      if (key == null || value is! Map) continue;
      items.add(RentalBooking.fromMap(key, value));
    }
    items.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return reverse ? items.reversed.toList() : items;
  }
}
