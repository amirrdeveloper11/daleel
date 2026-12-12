import '../../protocol/lan_protocol.dart';
import 'lan_session.dart';

/// Per-session rate limiting and duplicate-request detection.
class RequestGuard {
  const RequestGuard._();

  /// Returns false when the session exceeded its per-minute budget.
  static bool allow(LanSession session, DateTime now) {
    session.recentMessages.removeWhere(
      (time) => now.difference(time) > const Duration(minutes: 1),
    );
    if (session.recentMessages.length >= LanLimits.maxMessagesPerMinute) {
      return false;
    }
    session.recentMessages.add(now);
    return true;
  }

  /// Returns true if [requestId] was already processed for this session.
  static bool isDuplicate(LanSession session, String requestId, DateTime now) {
    if (session.requestIds.containsKey(requestId)) return true;
    session.requestIds[requestId] = now;
    if (session.requestIds.length > LanLimits.maxTrackedRequestIds) {
      session.requestIds.remove(session.requestIds.keys.first);
    }
    return false;
  }
}

/// Counts failed join attempts per remote address so room-code guessing cannot
/// be sped up by opening a new connection after each rejection.
class JoinThrottle {
  JoinThrottle({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, List<DateTime>> _failures = <String, List<DateTime>>{};

  bool isBlocked(String address) =>
      _recent(address).length >= LanLimits.maxFailedJoinsPerAddress;

  void recordFailure(String address) {
    _recent(address).add(_clock());
  }

  void clear() => _failures.clear();

  List<DateTime> _recent(String address) {
    final now = _clock();
    final list = _failures.putIfAbsent(address, () => <DateTime>[]);
    list.removeWhere((t) => now.difference(t) > LanLimits.failedJoinWindow);
    if (list.isEmpty && _failures.length > 256) {
      _failures.remove(address);
      return <DateTime>[];
    }
    return list;
  }
}
