import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/rental_booking.dart';
import '../models/sport_item.dart';
import '../services/rental_service.dart';
import '../theme/app_theme.dart';

/// Displays the signed-in user's real-time booking history (`GalleryFragment` parity).
class BookingsScreen extends StatelessWidget {
  const BookingsScreen({
    super.key,
    required this.username,
    required this.rentalService,
  });

  final String username;
  final RentalService rentalService;

  Future<void> _confirmCancel(BuildContext context, String bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: const Text(
          'Are you sure you want to cancel this booking? This court slot will become available for others.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: AppTheme.crimsonText),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await rentalService.cancelBooking(bookingId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reservation Cancelled')),
    );
  }

  Future<void> _openWebsite(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RentalBooking>>(
      stream: rentalService.watchUserBookings(username),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Error loading bookings.',
              style: TextStyle(
                color: AppTheme.cyan,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Querying Archives...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.cyan,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.9,
                  ),
                ),
                SizedBox(height: 24),
                CircularProgressIndicator(color: AppTheme.cyan),
              ],
            ),
          );
        }

        final bookings = snapshot.data!;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'You have ${bookings.length} venue reservations.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.cyan,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: bookings.isEmpty
                    ? const Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text(
                            'No sports venue bookings found.',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: bookings.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = bookings[index];
                          final emoji = emojiForSport(item.sportName);
                          final statusBadge =
                              item.isActive ? '🟢 ACTIVE' : '🔴 CANCELLED';

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.neonCardDecoration(radius: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$emoji ${item.sportName}\n'
                                  '📍 Venue: ${item.location}\n'
                                  '📅 Date: ${item.bookingDateStr}\n'
                                  'Status: $statusBadge',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    height: 1.45,
                                  ),
                                ),
                                if (item.venueUrl.isNotEmpty ||
                                    item.isActive) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (item.venueUrl.isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(right: 8),
                                          child: OutlinedButton(
                                            onPressed: () =>
                                                _openWebsite(item.venueUrl),
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(
                                                color: AppTheme.cyanBorder,
                                              ),
                                              foregroundColor: Colors.white,
                                            ),
                                            child: const Text(
                                              '🌐 Website',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                      if (item.isActive)
                                        OutlinedButton(
                                          onPressed: () =>
                                              _confirmCancel(context, item.id),
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(
                                              color: AppTheme.crimsonBorder,
                                            ),
                                            foregroundColor: Colors.red,
                                          ),
                                          child: const Text(
                                            '❌ Cancel',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
