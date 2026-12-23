import 'package:clt/core/text/text_normalizer.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';

class FixedCostMatcher {
  const FixedCostMatcher();

  Recurrence? match(String? spokenName, List<Recurrence> options) {
    final wanted = _normalize(spokenName ?? '');
    if (wanted.isEmpty) return null;
    String keyOf(Recurrence r) => _normalize('${r.description} ${r.place ?? ''}');
    return options.where((r) => _normalize(r.description) == wanted).firstOrNull ??
        options.where((r) => keyOf(r).contains(wanted)).firstOrNull ??
        options.where((r) => wanted.contains(_normalize(r.description))).firstOrNull;
  }

  static String _normalize(String text) =>
      TextNormalizer.fold(text)
          .replaceAll(RegExp(r'\(.*?\)'), ' ')
          .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
          .trim();
}
