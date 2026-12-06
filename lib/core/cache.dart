// Stale-while-revalidate: data ya mwisho inahifadhiwa kwenye kifaa, inaonyeshwa
// mara moja app ikifunguliwa, kisha data mpya ya seva inaichukua nafasi
// ikifika (bila spinner, hata mtandao ukiwa wa polepole au haupo).
import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalCache {
  static final _prefs = SharedPreferencesAsync();
  static const _prefix = 'swr:';

  static Future<List<Map<String, dynamic>>?> read(String key) async {
    try {
      final raw = await _prefs.getString('$_prefix$key');
      if (raw == null) return null;
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String key, List<Map<String, dynamic>> rows) async {
    try {
      await _prefs.setString('$_prefix$key', jsonEncode(rows));
    } catch (_) {
      /* cache si lazima */
    }
  }

  /// Inafuta cache yote (mtumiaji akitoka, data yake isibaki kwenye kifaa).
  static Future<void> clear() async {
    try {
      final keys = await _prefs.getKeys();
      await _prefs.clear(allowList: keys.where((k) => k.startsWith(_prefix)).toSet());
    } catch (_) {}
  }
}

/// Inatoa data iliyohifadhiwa kwanza (kama ipo), kisha kila toleo jipya la
/// [live], na kulihifadhi. Cache inaandikwa kwa kuchelewa kidogo ili mabadiliko
/// mengi ya realtime yasiandike diski kila mara.
Stream<List<Map<String, dynamic>>> swr(String key, Stream<List<Map<String, dynamic>>> live, {int keep = 200}) async* {
  final cached = await LocalCache.read(key);
  if (cached != null) yield cached;
  Timer? debounce;
  try {
    await for (final rows in live) {
      yield rows;
      debounce?.cancel();
      debounce = Timer(
        const Duration(milliseconds: 800),
        () => LocalCache.write(key, rows.length > keep ? rows.sublist(0, keep) : rows),
      );
    }
  } finally {
    debounce?.cancel();
  }
}
