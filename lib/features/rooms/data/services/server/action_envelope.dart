import '../../../../../core/utils/secure_random.dart';
import '../../protocol/lan_protocol.dart';
import 'lan_session.dart';
import 'request_guard.dart';

/// A validated, authenticated client action.
class ActionEnvelope {
  const ActionEnvelope({
    required this.type,
    required this.requestId,
    required this.payload,
  });

  final String type;
  final String requestId;
  final Map<String, dynamic> payload;
}

/// Outcome of envelope validation: either an [envelope] to execute, a
/// [duplicateOf] request id to acknowledge, or an error [code]/[message].
typedef EnvelopeResult = ({
  ActionEnvelope? envelope,
  String? duplicateOf,
  String? code,
  String? message,
  bool closeSocket,
});

class ActionEnvelopeValidator {
  const ActionEnvelopeValidator._();

  static EnvelopeResult validate(
    LanSession session,
    Map<String, dynamic> message,
    DateTime now,
  ) {
    EnvelopeResult fail(String code, String text, {bool close = false}) => (
      envelope: null,
      duplicateOf: null,
      code: code,
      message: text,
      closeSocket: close,
    );

    if (session.expiresAt.isBefore(now)) {
      return fail(
        LanErrorCode.sessionExpired,
        'Session has expired.',
        close: true,
      );
    }
    final token = message['sessionToken'];
    if (token is! String || !constantTimeEquals(token, session.token)) {
      return fail(LanErrorCode.unauthorized, 'Session token is invalid.');
    }
    final requestId = message['requestId']?.toString() ?? '';
    if (requestId.isEmpty || requestId.length > LanLimits.maxRequestIdLength) {
      return fail(
        LanErrorCode.invalidRequest,
        'A valid request id is required.',
      );
    }
    if (!RequestGuard.allow(session, now)) {
      return fail(
        LanErrorCode.rateLimited,
        'Too many requests. Please slow down.',
      );
    }
    if (RequestGuard.isDuplicate(session, requestId, now)) {
      return (
        envelope: null,
        duplicateOf: requestId,
        code: null,
        message: null,
        closeSocket: false,
      );
    }
    final rawPayload = message['payload'];
    return (
      envelope: ActionEnvelope(
        type: message['type']?.toString() ?? '',
        requestId: requestId,
        payload: rawPayload is Map<String, dynamic>
            ? rawPayload
            : const <String, dynamic>{},
      ),
      duplicateOf: null,
      code: null,
      message: null,
      closeSocket: false,
    );
  }
}
