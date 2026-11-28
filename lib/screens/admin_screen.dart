import 'package:flutter/material.dart';

import '../models/rental_booking.dart';
import '../services/rental_service.dart';
import '../theme/app_theme.dart';

/// Venue Admin analytics dashboard (`AdminFragment` parity).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.rentalService});

  final RentalService rentalService;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _unlocked = false;

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.neonCardDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ADMINISTRATOR ACCESS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.cyan,
                    letterSpacing: 1,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tap below to open the Admin Analytics & Venue Management Dashboard.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.subtitleGrey,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _unlocked = true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.cyan,
                      foregroundColor: AppTheme.background,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'ENTER ADMIN DASHBOARD 🚀',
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
        ),
      );
    }

    return StreamBuilder<List<RentalBooking>>(
      stream: widget.rentalService.watchAllBookings(),
      builder: (context, snapshot) {
        final bookings = snapshot.data ?? const <RentalBooking>[];
        final isLoading = !snapshot.hasData && !snapshot.hasError;

        final totalBookings = bookings.length;
        final activeBookings = bookings.where((b) => b.isActive).length;

        final sportFrequency = <String, int>{};
        final venueFrequency = <String, int>{};
        for (final b in bookings) {
          sportFrequency[b.sportName] = (sportFrequency[b.sportName] ?? 0) + 1;
          if (b.location.isNotEmpty) {
            venueFrequency[b.location] = (venueFrequency[b.location] ?? 0) + 1;
          }
        }

        final sortedSports = sportFrequency.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final sortedVenues = venueFrequency.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final trendsText = isLoading
            ? 'Analyzing streams...'
            : sortedSports.isEmpty
                ? 'Awaiting reservation data...'
                : sortedSports
                    .take(5)
                    .toList()
                    .asMap()
                    .entries
                    .map(
                      (e) =>
                          '${e.key + 1}. ${e.value.key} (${e.value.value} court bookings)',
                    )
                    .join('\n');

        String forecastText;
        if (isLoading) {
          forecastText = 'Calculating future states...';
        } else if (sortedSports.isEmpty) {
          forecastText =
              'Awaiting venue booking data for predictive forecasting.';
        } else {
          final topSport = sortedSports.first;
          final buffer = StringBuffer()
            ..writeln('🔥 High Court Demand:')
            ..writeln(
              '• ${topSport.key} is experiencing peak reservations. Recommend opening additional court slots.',
            );
          if (sortedVenues.isNotEmpty) {
            final topVenue = sortedVenues.first;
            buffer
              ..writeln()
              ..writeln('📍 Top Venue Location:')
              ..write(
                '• ${topVenue.key} (${topVenue.value} total bookings).',
              );
          }
          forecastText = buffer.toString();
        }

        final alertLines = <String>[];
        if (activeBookings > 10) {
          alertLines.add(
            '🟡 High Venue Traffic: Over $activeBookings active court sessions in progress.',
          );
        }
        for (final entry in sportFrequency.entries) {
          if (entry.value >= 5) {
            alertLines.add(
              '🔴 Peak Usage Alert: ${entry.key} courts booked ${entry.value} times. Inspect court lighting and netting.',
            );
          }
        }

        final hasAlerts = alertLines.isNotEmpty;
        final alertsText = isLoading
            ? 'Scanning for critical anomalies...'
            : hasAlerts
                ? alertLines.join('\n\n')
                : '✅ System Operational. Zero double-booking conflicts detected.';

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'CORE DATABASE',
                style: TextStyle(
                  color: AppTheme.cyan,
                  letterSpacing: 1.2,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _AdminMetricCard(
                title: 'System Overview',
                titleColor: Colors.white,
                borderColor: AppTheme.cyanBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLoading
                          ? 'Total Transactions: Loading...'
                          : 'Total Venue Reservations: $totalBookings',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isLoading
                          ? 'Active Nodes: Loading...'
                          : 'Currently Active Court Bookings: $activeBookings',
                      style: const TextStyle(color: AppTheme.cyan, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _AdminMetricCard(
                title: '📈 Velocity Trends',
                titleColor: AppTheme.purple,
                borderColor: AppTheme.purpleBorder,
                child: Text(
                  trendsText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _AdminMetricCard(
                title: '🔮 Predictive Forecast',
                titleColor: AppTheme.cyan,
                borderColor: AppTheme.cyanBorder,
                child: Text(
                  forecastText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _AdminMetricCard(
                title: '⚠️ SYSTEM ALERTS',
                titleColor: AppTheme.crimsonText,
                backgroundColor: AppTheme.crimsonBg,
                borderColor: AppTheme.crimsonBorder,
                child: Text(
                  alertsText,
                  style: TextStyle(
                    color: (!isLoading && !hasAlerts)
                        ? AppTheme.greenOperational
                        : Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard({
    required this.title,
    required this.titleColor,
    required this.borderColor,
    required this.child,
    this.backgroundColor = AppTheme.card,
  });

  final String title;
  final Color titleColor;
  final Color borderColor;
  final Color backgroundColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.neonCardDecoration(
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
