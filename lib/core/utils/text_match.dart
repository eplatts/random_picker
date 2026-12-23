/// Whether [text] matches a search [query]: a case-insensitive substring
/// match, ignoring leading/trailing whitespace in the query. An empty query
/// matches everything.
bool matchesQuery(String text, String query) {
  final needle = query.trim().toLowerCase();
  return needle.isEmpty || text.toLowerCase().contains(needle);
}
