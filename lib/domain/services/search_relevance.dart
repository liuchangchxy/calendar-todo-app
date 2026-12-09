/// §14.3 relevance tiers, lowest first.
///
/// Kept as constants so the SQL ranking and the in-memory ranking of a page
/// cannot drift apart: the DAO orders by a SQL `CASE` built from these
/// numbers, and re-sorting a joined page uses the same ones.
abstract final class SearchTier {
  static const int none = 0;
  static const int notes = 1;
  static const int location = 2;
  static const int tagOrCalendar = 3;
  static const int titleContains = 4;
  static const int titlePrefix = 5;
  static const int exactTitle = 6;
}

/// The LIKE patterns a query produces, with SQL wildcards escaped so a title
/// containing `%` or `_` is searched for literally.
class SearchPattern {
  SearchPattern(String query)
    : needle = query.trim().toLowerCase(),
      contains = '%${_escape(query.trim().toLowerCase())}%',
      prefix = '${_escape(query.trim().toLowerCase())}%';

  final String needle;

  /// `%needle%`
  final String contains;

  /// `needle%`
  final String prefix;

  static String _escape(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
}

/// The `ESCAPE` character the DAOs pair with [SearchPattern].
const String kSearchLikeEscape = r'\';

/// The in-memory half of §14.3 for rows found through a joined tag/calendar
/// name: the DAO already ranked them, but a page assembled on the client may
/// mix tiers, so it is re-sorted with the same rules.
int searchTierOf({
  required String title,
  required String? notes,
  required String? location,
  required bool tagOrCalendarHit,
  required String query,
}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return SearchTier.none;
  final lowerTitle = title.toLowerCase();
  if (lowerTitle == needle) return SearchTier.exactTitle;
  if (lowerTitle.startsWith(needle)) return SearchTier.titlePrefix;
  if (lowerTitle.contains(needle)) return SearchTier.titleContains;
  if (tagOrCalendarHit) return SearchTier.tagOrCalendar;
  if (location != null && location.toLowerCase().contains(needle)) {
    return SearchTier.location;
  }
  if (notes != null && notes.toLowerCase().contains(needle)) {
    return SearchTier.notes;
  }
  return SearchTier.none;
}

/// True when a naive "did this row match the query" test would accept it —
/// the same fields the DAOs search, used by widgets that highlight a hit.
bool searchMatches({
  required String title,
  required String? notes,
  required String? location,
  required String query,
}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return false;
  return title.toLowerCase().contains(needle) ||
      (notes?.toLowerCase().contains(needle) ?? false) ||
      (location?.toLowerCase().contains(needle) ?? false);
}
