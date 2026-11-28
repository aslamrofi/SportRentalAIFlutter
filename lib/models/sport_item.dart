/// Represents a selectable sport category and its default hourly rate.
class SportItem {
  const SportItem({
    required this.name,
    required this.hourlyRate,
    required this.placeTypes,
  });

  final String name;
  final int hourlyRate;
  final List<String> placeTypes;

  /// Returns the sport name stripped of emojis and symbols for search queries.
  String get cleanName =>
      name.replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '').trim();
}

const List<SportItem> kSportsList = [
  SportItem(
    name: 'Badminton 🏸',
    hourlyRate: 20,
    placeTypes: ['sports_complex', 'sports_club'],
  ),
  SportItem(
    name: 'Futsal ⚽',
    hourlyRate: 50,
    placeTypes: ['sports_complex', 'stadium'],
  ),
  SportItem(
    name: 'Tennis 🎾',
    hourlyRate: 30,
    placeTypes: ['sports_complex', 'park', 'sports_club'],
  ),
  SportItem(
    name: 'Basketball 🏀',
    hourlyRate: 40,
    placeTypes: ['sports_complex', 'park', 'athletic_field'],
  ),
  SportItem(
    name: 'Squash 🏸',
    hourlyRate: 25,
    placeTypes: ['sports_complex', 'sports_club'],
  ),
  SportItem(
    name: 'Volleyball 🏐',
    hourlyRate: 30,
    placeTypes: ['sports_complex', 'park'],
  ),
  SportItem(
    name: 'Swimming 🏊',
    hourlyRate: 15,
    placeTypes: ['swimming_pool', 'sports_complex'],
  ),
  SportItem(
    name: 'University Sports Complex 🏛️',
    hourlyRate: 35,
    placeTypes: ['university', 'sports_complex', 'stadium'],
  ),
];

/// Returns the display emoji for a stored sport name.
String emojiForSport(String sportName) {
  final lower = sportName.toLowerCase();
  if (lower.contains('badminton')) return '🏸';
  if (lower.contains('futsal')) return '⚽';
  if (lower.contains('basketball')) return '🏀';
  if (lower.contains('tennis')) return '🎾';
  if (lower.contains('squash')) return '🏸';
  if (lower.contains('volleyball')) return '🏐';
  if (lower.contains('swimming')) return '🏊';
  if (lower.contains('university')) return '🏛️';
  return '🏟️';
}
