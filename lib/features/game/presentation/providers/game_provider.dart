import 'package:flutter/foundation.dart';

/// Client-side presentation snapshot only. The authoritative engine remains on the host.
class GameProvider extends ChangeNotifier {
  Map<String, dynamic>? _snapshot;

  Map<String, dynamic>? get snapshot => _snapshot;
  bool get isActive => _snapshot?['status'] == 'playing';
  bool get isFinished => _snapshot != null && _snapshot!['status'] != 'playing';

  void updateSnapshot(Map<String, dynamic>? snapshot) {
    if (identical(_snapshot, snapshot)) return;
    _snapshot = snapshot;
    notifyListeners();
  }
}
