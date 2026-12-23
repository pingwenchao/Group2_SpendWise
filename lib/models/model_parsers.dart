/// Defensive parsing helpers shared by all SpendWise models so malformed
/// Firestore documents or legacy SQLite rows cannot crash parsing.
library;

int parseEpochMs(dynamic raw, {int fallback = 0}) {
  if (raw == null) return fallback;
  if (raw is int) return raw;
  if (raw is num) return raw.isFinite ? raw.toInt() : fallback;
  if (raw is DateTime) return raw.millisecondsSinceEpoch;
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    final asInt = int.tryParse(trimmed);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null && asDouble.isFinite) return asDouble.toInt();
    final asDate = DateTime.tryParse(trimmed);
    if (asDate != null) return asDate.millisecondsSinceEpoch;
    return fallback;
  }
  try {
    final dynamic ms = (raw as dynamic).millisecondsSinceEpoch;
    if (ms is int) return ms;
    if (ms is num && ms.isFinite) return ms.toInt();
  } catch (_) {
    // Ignore unsupported runtime types and fall back safely.
  }
  return fallback;
}

double parseDouble(dynamic raw, {double fallback = 0.0}) {
  if (raw == null) return fallback;
  if (raw is double) return raw.isFinite ? raw : fallback;
  if (raw is num) {
    final v = raw.toDouble();
    return v.isFinite ? v : fallback;
  }
  if (raw is String) {
    final parsed = double.tryParse(raw.trim());
    if (parsed != null && parsed.isFinite) return parsed;
  }
  return fallback;
}

int parseInt(dynamic raw, {int fallback = 0}) {
  if (raw == null) return fallback;
  if (raw is int) return raw;
  if (raw is num) return raw.isFinite ? raw.toInt() : fallback;
  if (raw is String) {
    final trimmed = raw.trim();
    final parsedInt = int.tryParse(trimmed);
    if (parsedInt != null) return parsedInt;
    final parsedDouble = double.tryParse(trimmed);
    if (parsedDouble != null && parsedDouble.isFinite) {
      return parsedDouble.toInt();
    }
  }
  return fallback;
}

bool parseBool(dynamic raw) {
  if (raw == true || raw == 1) return true;
  if (raw is String) {
    final lower = raw.trim().toLowerCase();
    return lower == 'true' || lower == '1';
  }
  return false;
}

String parseString(dynamic raw, {String fallback = ''}) {
  if (raw == null) return fallback;
  if (raw is String) return raw;
  return raw.toString();
}

String? parseNullableString(dynamic raw) {
  if (raw == null) return null;
  final str = raw is String ? raw : raw.toString();
  final trimmed = str.trim();
  return trimmed.isEmpty ? null : str;
}
