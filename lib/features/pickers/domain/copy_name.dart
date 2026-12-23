import 'package:random_picker/features/pickers/domain/label_limits.dart';

final RegExp _copySuffix = RegExp(r'\s+copy(\s+\d+)?$', caseSensitive: false);

/// The name for a duplicate of [original]: "X copy", then "X copy 2",
/// "X copy 3", ... — the first one not already in [existingNames]
/// (compared case-insensitively).
///
/// An existing trailing "copy"/"copy N" on [original] is dropped first, so
/// duplicating a copy gives "X copy 2" rather than "X copy copy". The result
/// never exceeds [maxLength]: the original's name is shortened to make room
/// for the suffix, never the other way round.
String nextCopyName(
  String original,
  Iterable<String> existingNames, {
  int maxLength = kLabelMaxLength,
}) {
  final taken = {for (final name in existingNames) name.trim().toLowerCase()};
  final stripped = original.trim().replaceFirst(_copySuffix, '');
  final base = stripped.isEmpty ? original.trim() : stripped;

  for (var n = 1;; n++) {
    final suffix = n == 1 ? ' copy' : ' copy $n';
    final room = maxLength - suffix.length;
    final shortened = base.length > room ? _truncate(base, room) : base;
    final candidate = '${shortened.trimRight()}$suffix';
    if (!taken.contains(candidate.toLowerCase())) return candidate;
  }
}

/// Cuts [text] to at most [length] UTF-16 code units without leaving half of
/// a surrogate pair (e.g. an emoji) at the end.
String _truncate(String text, int length) {
  var end = length;
  final lastKept = text.codeUnitAt(end - 1);
  if (lastKept >= 0xD800 && lastKept <= 0xDBFF) end--;
  return text.substring(0, end);
}
