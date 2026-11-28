/// Represents a venue reservation stored in Firebase Realtime Database (`rentals/`).
class RentalBooking {
  const RentalBooking({
    required this.id,
    required this.userId,
    required this.sportName,
    required this.itemName,
    required this.location,
    required this.venueUrl,
    required this.bookingDateMillis,
    required this.bookingDateStr,
    required this.dailyRate,
    required this.totalPrice,
    required this.timestamp,
    required this.status,
  });

  final String id;
  final String userId;
  final String sportName;
  final String itemName;
  final String location;
  final String venueUrl;
  final int bookingDateMillis;
  final String bookingDateStr;
  final int dailyRate;
  final int totalPrice;
  final int timestamp;
  final String status;

  bool get isActive => status.toLowerCase() == 'active';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  factory RentalBooking.fromMap(String id, Map<dynamic, dynamic> map) {
    final sport = map['sportName']?.toString() ??
        map['itemName']?.toString() ??
        'Sport';
    return RentalBooking(
      id: id,
      userId: map['userId']?.toString() ?? '',
      sportName: sport,
      itemName: map['itemName']?.toString() ?? sport,
      location: map['location']?.toString() ?? 'Unknown Venue',
      venueUrl: map['venueUrl']?.toString() ?? '',
      bookingDateMillis: _parseInt(map['bookingDateMillis']),
      bookingDateStr: map['bookingDateStr']?.toString() ?? 'N/A',
      dailyRate: _parseInt(map['dailyRate']),
      totalPrice: _parseInt(map['totalPrice']),
      timestamp: _parseInt(map['timestamp']),
      status: map['status']?.toString() ?? 'active',
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
