import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/match_record.dart';

class HistoryProvider extends ChangeNotifier {
  List<MatchRecord> _records = const [];
  List<MatchRecord> get records => _records;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('daleel.history');
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _records = decoded
          .whereType<Map<String, dynamic>>()
          .map(MatchRecord.fromJson)
          .toList(growable: false);
    } catch (_) {
      _records = const [];
    }
    notifyListeners();
  }

  Future<void> add(MatchRecord record) async {
    _records = [record, ..._records].take(50).toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'daleel.history',
      jsonEncode(_records.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> clear() async {
    _records = const [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('daleel.history');
    notifyListeners();
  }
}
